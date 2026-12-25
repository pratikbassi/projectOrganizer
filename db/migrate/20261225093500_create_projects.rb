class CreateProjects < ActiveRecord::Migration[8.1]
  def change
    create_table :projects do |t|
      t.references :team, null: false, foreign_key: true, index: false
      t.string :name, null: false
      t.text :description, null: false, default: ""
      t.datetime :archived_at

      t.timestamps
      t.index [ :team_id, :archived_at ]
    end

    create_table :columns do |t|
      t.references :project, null: false, foreign_key: true, index: false
      t.string :name, null: false
      t.integer :position, null: false

      t.timestamps
      t.index [ :project_id, :position ]
    end

    create_table :tickets do |t|
      t.references :project, null: false, foreign_key: true, index: false
      t.references :column, null: false, foreign_key: true
      t.references :assignee, foreign_key: { to_table: :users, on_delete: :nullify }
      t.string :title, null: false
      t.text :description, null: false, default: ""
      t.string :priority, null: false, default: "medium"
      t.date :due_on

      t.timestamps
      # Reads a whole board in order without sorting.
      t.index [ :project_id, :id ]
    end
  end
end
