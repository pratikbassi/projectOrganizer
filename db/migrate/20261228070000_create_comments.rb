class CreateComments < ActiveRecord::Migration[8.1]
  def change
    add_column :tickets, :comments_count, :integer, null: false, default: 0

    create_table :comments do |t|
      t.references :ticket, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :user, null: false, foreign_key: true
      t.text :body, null: false

      t.timestamps
      t.index [ :ticket_id, :created_at, :id ]
    end
  end
end
