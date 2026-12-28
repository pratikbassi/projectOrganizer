class CreateTicketLinks < ActiveRecord::Migration[8.1]
  def change
    create_table :ticket_links do |t|
      t.references :from_ticket, null: false, foreign_key: { to_table: :tickets, on_delete: :cascade }
      t.references :to_ticket, null: false, foreign_key: { to_table: :tickets, on_delete: :cascade }
      t.string :kind, null: false
      t.timestamps
    end

    add_index :ticket_links, [ :from_ticket_id, :to_ticket_id, :kind ], unique: true
  end
end
