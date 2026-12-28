class CreateProjectTeams < ActiveRecord::Migration[8.1]
  def change
    create_table :project_teams do |t|
      t.references :project, null: false, foreign_key: true
      t.references :team, null: false, foreign_key: true
      t.string :access, null: false, default: "editor"
      t.timestamps
    end

    add_index :project_teams, [ :project_id, :team_id ], unique: true

    reversible do |dir|
      dir.up do
        execute <<~SQL
          INSERT INTO project_teams (project_id, team_id, access, created_at, updated_at)
          SELECT id, team_id, 'editor', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP FROM projects
        SQL
      end
    end
  end
end
