class InsuranceCampaign < ApplicationRecord
  belongs_to :account
  belongs_to :created_by, class_name: 'User', optional: true
  has_many :insurance_campaign_clients, dependent: :destroy

  validates :name, presence: true

  def client_count
    insurance_campaign_clients.count
  end

  def conversion_rate
    total = insurance_campaign_clients.count
    return 0.0 if total.zero?

    converted = insurance_campaign_clients.where(status: 'converted').count
    (converted.to_f / total * 100).round(1)
  end
end
