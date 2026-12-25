class CreateTeams < ActiveRecord::Migration[8.1]
  def change
    create_table :teams do |t|
      t.string :name, null: false

      t.timestamps
    end

    create_table :memberships do |t|
      t.references :team, null: false, foreign_key: true, index: false
      t.references :user, null: false, foreign_key: true
      t.string :role, null: false, default: "member"

      t.timestamps
      t.index [ :team_id, :user_id ], unique: true
    end

    create_table :invitations do |t|
      t.references :team, null: false, foreign_key: true, index: false
      t.references :invited_by, null: false, foreign_key: { to_table: :users }
      t.string :email_address, null: false
      t.string :role, null: false, default: "member"
      t.datetime :sent_at, null: false

      t.timestamps
      t.index [ :team_id, :email_address ], unique: true
    end
  end
end
