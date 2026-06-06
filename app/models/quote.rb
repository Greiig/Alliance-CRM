class Quote < ApplicationRecord
  belongs_to :account

  enum status: {
    new_lead:  0,
    contacted: 1,
    qualified: 2,
    proposal:  3,
    closing:   4,
    won:       5,
    lost:      6
  }

  validates :email, presence: true
  validates :webhook_id, uniqueness: true, allow_blank: true
end
