class AddTeamToTickets < ActiveRecord::Migration[8.1]
  def change
    add_reference :tickets, :team, foreign_key: true

    reversible do |dir|
      dir.up do
        execute <<~SQL
          UPDATE tickets SET team_id = projects.team_id
          FROM projects WHERE tickets.project_id = projects.id
        SQL
      end
    end

    change_column_null :tickets, :team_id, false
  end
end
