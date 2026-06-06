require 'openssl'

class Webhooks::QuotesController < ActionController::API
  before_action :verify_signature, if: -> { ENV['QUOTES_WEBHOOK_TOKEN'].present? }

  def process_payload
    account = Account.find_by(id: payload[:account_id]) || Account.first
    return head :unprocessable_entity unless account

    data     = payload[:data] || {}
    customer = data[:customer] || {}
    premium  = data[:calculated_premium] || {}

    quote = account.quotes.find_or_initialize_by(webhook_id: payload[:webhook_id].presence)

    quote.assign_attributes(
      event:            payload[:event],
      reference:        data[:reference],
      quote_id:         data[:quote_id],
      product_code:     data[:product_code],
      product_name:     data[:product_name],
      client_type:      data[:client_type],
      name:             customer[:name],
      email:            customer[:email],
      phone:            customer[:phone],
      premium_total:    premium[:total],
      premium_currency: premium[:currency],
      status:           map_status(data[:status]),
      ip_address:       request.remote_ip,
      submitted_at:     data[:submitted_at],
      received_at:      Time.current
    )

    if quote.save
      head :ok
    else
      render json: { errors: quote.errors.full_messages }, status: :unprocessable_entity
    end
  end

  private

  def payload
    @payload ||= request.request_parameters.with_indifferent_access
  end

  def map_status(status)
    case status.to_s.downcase
    when 'new', 'new_lead'  then 'new_lead'
    when 'contacted'        then 'contacted'
    when 'qualified'        then 'qualified'
    when 'proposal'         then 'proposal'
    when 'closing'          then 'closing'
    when 'won', 'converted' then 'won'
    when 'lost'             then 'lost'
    else 'new_lead'
    end
  end

  def verify_signature
    signature_header = request.headers['X-AQC-Signature'] || request.headers['HTTP_X_AQC_SIGNATURE']
    return head :unauthorized unless signature_header.present?

    raw_body = request.body.read
    request.body.rewind

    expected = "sha256=#{OpenSSL::HMAC.hexdigest('SHA256', ENV['QUOTES_WEBHOOK_TOKEN'], raw_body)}"
    head :unauthorized unless ActiveSupport::SecurityUtils.secure_compare(expected, signature_header)
  end
end
