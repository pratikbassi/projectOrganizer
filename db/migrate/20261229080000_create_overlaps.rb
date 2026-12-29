class CreateOverlaps < ActiveRecord::Migration[8.1]
  def change
    create_table :overlaps do |t|
      t.references :ticket, null: false, foreign_key: { on_delete: :cascade }
      t.references :other_ticket, null: false, foreign_key: { to_table: :tickets, on_delete: :cascade }
      t.float :score, null: false
      t.string :status, null: false, default: "open"
      t.timestamps
    end

    add_index :overlaps, [ :ticket_id, :other_ticket_id ], unique: true
    add_index :overlaps, [ :status, :score, :id ]
    add_check_constraint :overlaps, "ticket_id < other_ticket_id", name: "overlaps_ticket_order"
  end
end
