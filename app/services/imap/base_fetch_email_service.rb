require 'net/imap'

class Imap::BaseFetchEmailService
  MAX_MESSAGES_PER_SYNC = 500

  pattr_initialize [:channel!, :interval]

  def fetch_emails
    # Override this method
  end

  def perform
    inbound_emails = fetch_emails
    terminate_imap_connection

    inbound_emails
  end

  private

  def authentication_type
    # Override this method
  end

  def imap_password
    # Override this method
  end

  def imap_client
    @imap_client ||= build_imap_client
  end

  def mail_info_logger(inbound_mail, uid)
    return if Rails.env.test?

    Rails.logger.info("
      #{channel.provider} Email id: #{inbound_mail.from} - message_source_id: #{inbound_mail.message_id} - uid: #{uid}")
  end

  def email_already_present?(channel, message_id)
    channel.inbox.messages.find_by(source_id: message_id).present?
  end

  def fetch_mail_for_channel
    uid_message_pairs = fetch_message_ids_with_uids

    max_uid = nil
    results = uid_message_pairs.filter_map do |uid, message_id|
      max_uid = max_uid ? [max_uid, uid].max : uid
      process_message_by_uid(uid, message_id)
    end

    save_last_uid(max_uid) if max_uid
    results
  end

  def fetch_message_ids_with_uids
    uids = fetch_available_uids

    Rails.logger.info "[IMAP::FETCH_EMAIL_SERVICE] Fetching mails from #{channel.email}, found #{uids.length} UIDs."

    uid_message_pairs = []
    uids.each_slice(MAX_MESSAGES_PER_SYNC).each do |batch|
      append_message_ids_for_uid_batch(batch, uid_message_pairs)
      break if uid_message_pairs.length >= MAX_MESSAGES_PER_SYNC
    end

    uid_message_pairs
  end

  def fetch_available_uids
    last_uid = stored_last_uid

    if last_uid > 0
      # Incremental sync: only fetch messages after the last processed UID
      uids = imap_client.uid_search(['UID', "#{last_uid + 1}:*"])
    else
      # First run: use inbox creation date (capped at 7 days) to avoid importing old backlog
      uids = imap_client.uid_search(['SINCE', initial_since_date])
    end

    uids || []
  rescue Net::IMAP::NoResponseError, Net::IMAP::BadResponseError => e
    Rails.logger.error "[IMAP::FETCH_EMAIL_SERVICE] UID search failed for #{channel.email}: #{e.message}, falling back to date search"
    imap_client.uid_search(['SINCE', since]) rescue []
  end

  def append_message_ids_for_uid_batch(uid_batch, uid_message_pairs)
    batch_data = imap_client.uid_fetch(uid_batch, 'BODY.PEEK[HEADER]')

    Rails.logger.info "[IMAP::FETCH_EMAIL_SERVICE] Fetching batch for #{channel.email}. Found #{batch_data&.length} messages."

    return if batch_data.blank?

    batch_data.each do |data|
      uid = data.attr['UID']
      entry = build_message_id_entry(data.attr['BODY[HEADER]'], uid)
      next if entry.nil?

      uid_message_pairs.push(entry)
      break if uid_message_pairs.length >= MAX_MESSAGES_PER_SYNC
    end
  end

  def build_message_id_entry(header_str, uid)
    mail = build_mail_from_string(header_str)
    return nil if MailPresenter.new(mail, channel.account).notification_email_from_chatwoot?

    message_id = mail.message_id
    return nil if message_id.blank?
    return nil if email_already_present?(channel, message_id)

    [uid, message_id]
  end

  def process_message_by_uid(uid, message_id)
    if message_id.blank?
      Rails.logger.info "[IMAP::FETCH_EMAIL_SERVICE] Empty message id for UID #{uid} in #{channel.email}."
      return
    end

    return if email_already_present?(channel, message_id)

    result = imap_client.uid_fetch(uid, 'RFC822')
    if result.blank?
      Rails.logger.info "[IMAP::FETCH_EMAIL_SERVICE] Fetch failed for #{channel.email} UID #{uid}."
      return
    end

    mail_str = result[0].attr['RFC822']
    return if mail_str.blank?

    inbound_mail = build_mail_from_string(mail_str)
    mail_info_logger(inbound_mail, uid)
    inbound_mail
  end

  def build_imap_client
    imap = Net::IMAP.new(channel.imap_address, port: channel.imap_port, ssl: channel.imap_enable_ssl)
    Imap::Authentication.authenticate!(imap, authentication_type, channel.imap_login, imap_password)

    imap.select('INBOX')
    imap
  end

  def terminate_imap_connection
    imap_client.logout
  rescue Net::IMAP::Error => e
    Rails.logger.info "Logout failed for #{channel.email} - #{e.message}."
    imap_client.disconnect
  end

  def build_mail_from_string(raw_email_content)
    Mail.read_from_string(raw_email_content)
  end

  # The date to use on the very first sync — inbox creation date, capped at 7 days ago
  # to avoid importing a massive historical backlog.
  def initial_since_date
    inbox_created = channel.inbox.created_at.to_date
    cutoff = [inbox_created, 7.days.ago.to_date].max
    cutoff.strftime('%d-%b-%Y')
  end

  # Fallback date for error recovery
  def since
    previous_day = Time.zone.today - (interval || 1).to_i
    previous_day.strftime('%d-%b-%Y')
  end

  def stored_last_uid
    (channel.provider_config || {})['last_imap_uid'].to_i
  end

  def save_last_uid(uid)
    return if uid.nil?

    updated_config = (channel.provider_config || {}).merge('last_imap_uid' => uid)
    channel.update_column(:provider_config, updated_config)
  rescue StandardError => e
    Rails.logger.error "[IMAP::FETCH_EMAIL_SERVICE] Failed to save last UID for #{channel.email}: #{e.message}"
  end
end
