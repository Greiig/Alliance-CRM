class CreateInsuranceCampaigns < ActiveRecord::Migration[7.1]
  def change
    create_table :insurance_campaigns do |t|
      t.references :account, null: false, foreign_key: true
      t.bigint :created_by_id
      t.string :name, null: false
      t.string :campaign_type, default: 'renewal'
      t.string :status, default: 'active'
      t.text :description
      t.date :start_date
      t.date :end_date
      t.decimal :budget, precision: 18, scale: 2
      t.jsonb :search_criteria, default: {}
      t.timestamps
    end
  end
end
