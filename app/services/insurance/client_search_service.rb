module Insurance
  class ClientSearchService
    PERMITTED = %i[policy_type expiry_from expiry_to min_premium max_premium days_to_expiry].freeze

    BASE_SQL = <<~SQL.freeze
      WITH RankedStats AS (
        SELECT
          p.resolved_name,
          sf.insurance_holder_shortname,
          sf.insurance_ref,
          CONVERT(DATE, sf.cover_start_date) AS cover_start,
          CONVERT(DATE, sf.expiry_date)       AS expiry_date,
          sf.premium_total,
          sf.product_code,
          c.number AS contact_number,
          ROW_NUMBER() OVER (PARTITION BY sf.insurance_ref ORDER BY sf.stats_folder_cnt DESC) AS rn
        FROM Stats_Folder sf
        JOIN Party p                  ON p.party_cnt              = sf.insurance_holder_cnt
        JOIN Party_Personal_Client ppc ON ppc.party_cnt           = p.party_cnt
        JOIN Party_Address_Usage pa   ON pa.party_cnt             = p.party_cnt
        JOIN Address a                ON a.address_cnt            = pa.address_cnt
        JOIN Address_Usage_Type at    ON at.address_usage_type_id = pa.address_usage_type_id
        JOIN Party_Contact_Usage pcu  ON pcu.party_cnt            = p.party_cnt
        JOIN Contact c                ON c.contact_cnt            = pcu.contact_cnt
        WHERE sf.business_type_id = 1
          AND sf.transaction_type_id IN (4, 9, 10)
      )
      SELECT
        resolved_name,
        insurance_holder_shortname,
        insurance_ref,
        cover_start,
        expiry_date,
        premium_total,
        product_code,
        contact_number
      FROM RankedStats
      WHERE rn = 1
    SQL

    def initialize(params = {})
      @params = params.symbolize_keys.slice(*PERMITTED)
    end

    def call
      raise 'Insurance DB credentials not configured.' unless db_configured?

      clients = query_sqlserver
      { success: true, data: clients }
    rescue StandardError => e
      Rails.logger.error "[InsuranceDB] #{e.message}"
      { success: false, error: e.message, data: [] }
    end

    private

    def db_configured?
      ENV['INSURANCE_DB_HOST'].present?
    end

    def query_sqlserver
      require 'tiny_tds'

      client = TinyTds::Client.new(
        username: ENV['INSURANCE_DB_USER'],
        password: ENV['INSURANCE_DB_PASSWORD'],
        host:     ENV['INSURANCE_DB_HOST'],
        port:     (ENV['INSURANCE_DB_PORT'] || 1433).to_i,
        database: ENV['INSURANCE_DB_DATABASE'],
        timeout:  30
      )

      result = client.execute(build_sql)
      rows   = result.map { |row| row }
      client.close

      today = Date.today
      rows.map do |row|
        expiry = row['expiry_date']
        days   = expiry ? (expiry.to_date - today).to_i : nil
        status = if    days.nil?    then 'Unknown'
                 elsif days < 0     then 'Expired'
                 elsif days <= 30   then 'Expiring Soon'
                 else                    'Active'
                 end
        {
          'ClientName'      => row['resolved_name'],
          'FirstName'       => row['insurance_holder_shortname'],
          'PolicyNumber'    => row['insurance_ref'],
          'PolicyType'      => row['product_code'],
          'CoverStart'      => row['cover_start']&.to_s,
          'ExpiryDate'      => expiry&.to_s,
          'DaysUntilExpiry' => days,
          'Premium'         => row['premium_total'],
          'ContactNumber'   => row['contact_number'],
          'Status'          => status,
        }
      end
    end

    def build_sql
      extra = []
      extra << "product_code = '#{esc(@params[:policy_type])}'"         if @params[:policy_type].present?
      extra << "expiry_date >= '#{@params[:expiry_from]}'"               if @params[:expiry_from].present?
      extra << "expiry_date <= '#{@params[:expiry_to]}'"                 if @params[:expiry_to].present?
      extra << "premium_total >= #{@params[:min_premium].to_f}"          if @params[:min_premium].present?
      extra << "premium_total <= #{@params[:max_premium].to_f}"          if @params[:max_premium].present?
      if @params[:days_to_expiry].present?
        extra << "expiry_date BETWEEN GETDATE() AND DATEADD(DAY, #{@params[:days_to_expiry].to_i}, GETDATE())"
      end

      suffix = extra.any? ? "\n  AND #{extra.join("\n  AND ")}" : ""
      BASE_SQL.sub("WHERE rn = 1", "WHERE rn = 1#{suffix}") + "\nORDER BY expiry_date ASC"
    end

    def esc(val)
      val.to_s.gsub("'", "''")
    end
  end
end
