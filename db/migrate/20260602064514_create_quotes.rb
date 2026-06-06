class CreateQuotes < ActiveRecord::Migration[7.1]
  def change
    create_table :quotes do |t|
      t.string :event
      t.string :webhook_id
      t.string :reference
      t.integer :quote_id
      t.string :product_code
      t.string :product_name
      t.string :client_type
      t.string :name
      t.string :email
      t.string :phone
      t.decimal :premium_total, precision: 15, scale: 2
      t.string :premium_currency, limit: 10
      t.integer :status, default: 0, null: false
      t.string :ip_address
      t.datetime :submitted_at
      t.datetime :received_at

      t.timestamps
    end

    add_index :quotes, :email
    add_index :quotes, :status
    add_index :quotes, :quote_id
    add_index :quotes, :webhook_id, unique: true
  end
end
