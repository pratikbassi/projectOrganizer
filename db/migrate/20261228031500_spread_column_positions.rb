class SpreadColumnPositions < ActiveRecord::Migration[8.1]
  def up
    change_column :columns, :position, :bigint

    # Keep the order boards already showed, with room to insert a column between two others.
    execute <<~SQL.squish
      UPDATE columns
      SET position = ranked.position
      FROM (
        SELECT id, ROW_NUMBER() OVER (PARTITION BY project_id ORDER BY position, id) * 1048576 AS position
        FROM columns
      ) ranked
      WHERE columns.id = ranked.id
    SQL

    remove_index :columns, [ :project_id, :position ]
    add_index :columns, [ :project_id, :position ], unique: true
  end

  def down
    remove_index :columns, [ :project_id, :position ]
    add_index :columns, [ :project_id, :position ]

    execute <<~SQL.squish
      UPDATE columns
      SET position = ranked.position
      FROM (
        SELECT id, ROW_NUMBER() OVER (PARTITION BY project_id ORDER BY position, id) - 1 AS position
        FROM columns
      ) ranked
      WHERE columns.id = ranked.id
    SQL

    change_column :columns, :position, :integer
  end
end
