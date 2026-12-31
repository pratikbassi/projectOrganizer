class CreateOrganizations < ActiveRecord::Migration[8.1]
  def change
    create_table :organizations do |t|
      t.string :name, null: false
      t.timestamps
    end

    add_reference :teams, :organization, foreign_key: true

    reversible do |dir|
      dir.up do
        execute <<~SQL
          INSERT INTO organizations (name, created_at, updated_at)
          SELECT 'Default organization', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
          WHERE EXISTS (SELECT 1 FROM teams)
        SQL
        execute "UPDATE teams SET organization_id = (SELECT id FROM organizations ORDER BY id LIMIT 1)"
      end
    end

    change_column_null :teams, :organization_id, false
  end
end
