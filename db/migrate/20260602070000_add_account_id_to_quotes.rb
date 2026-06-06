class AddAccountIdToQuotes < ActiveRecord::Migration[7.1]
  def change
    add_reference :quotes, :account, null: false, foreign_key: true, index: true
  end
end
