class AddPositionToTickets < ActiveRecord::Migration[8.1]
  def change
    add_column :tickets, :position, :bigint

    reversible do |direction|
      direction.up do
        # Keep the order boards already showed: tickets in a column, oldest first.
        execute <<~SQL.squish
          UPDATE tickets
          SET position = ranked.position
          FROM (
            SELECT id, ROW_NUMBER() OVER (PARTITION BY column_id ORDER BY id) * 1048576 AS position
            FROM tickets
          ) ranked
          WHERE tickets.id = ranked.id
        SQL
      end
    end

    change_column_null :tickets, :position, false
    remove_index :tickets, [ :project_id, :id ]
    add_index :tickets, [ :project_id, :column_id, :position ]
    add_index :tickets, [ :column_id, :position ], unique: true
  end
end
