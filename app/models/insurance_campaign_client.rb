class InsuranceCampaignClient < ApplicationRecord
  belongs_to :insurance_campaign

  STATUSES = %w[pending contacted converted not_interested].freeze

  validates :status, inclusion: { in: STATUSES }
end
