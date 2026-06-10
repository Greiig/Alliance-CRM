class CreateInsuranceCampaignClients < ActiveRecord::Migration[7.1]
  def change
    create_table :insurance_campaign_clients do |t|
      t.references :insurance_campaign, null: false, foreign_key: true
      t.string :client_name
      t.string :policy_number
      t.string :policy_type
      t.date :expiry_date
      t.decimal :premium, precision: 18, scale: 2
      t.string :contact_number
      t.string :business_type
      t.string :first_name
      t.string :status, default: 'pending'
      t.text :notes
      t.datetime :contacted_at
      t.timestamps
    end
    add_index :insurance_campaign_clients, :status
  end
end
