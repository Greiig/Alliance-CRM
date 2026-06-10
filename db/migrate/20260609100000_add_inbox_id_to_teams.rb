class AddInboxIdToTeams < ActiveRecord::Migration[7.1]
  def change
    add_column :teams, :inbox_id, :bigint
    add_index :teams, :inbox_id
  end
end
