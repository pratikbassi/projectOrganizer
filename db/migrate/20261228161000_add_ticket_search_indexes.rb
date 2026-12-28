class AddTicketSearchIndexes < ActiveRecord::Migration[8.1]
  def change
    enable_extension "pg_trgm"
    add_index :tickets, :title, using: :gin, opclass: :gin_trgm_ops, name: "index_tickets_on_title_trgm"
    add_index :tickets, :description, using: :gin, opclass: :gin_trgm_ops, name: "index_tickets_on_description_trgm"
  end
end
