# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_31_090000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pg_trgm"

  create_table "columns", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.string "name", null: false
    t.bigint "position", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["project_id", "position"], name: "index_columns_on_project_id_and_position", unique: true
  end

  create_table "comments", force: :cascade do |t|
    t.bigint "ticket_id", null: false
    t.bigint "user_id", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["ticket_id", "created_at", "id"], name: "index_comments_on_ticket_id_and_created_at_and_id"
    t.index ["user_id"], name: "index_comments_on_user_id"
  end

  create_table "invitations", force: :cascade do |t|
    t.bigint "team_id", null: false
    t.bigint "invited_by_id", null: false
    t.string "email_address", null: false
    t.string "role", default: "member", null: false
    t.datetime "sent_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["invited_by_id"], name: "index_invitations_on_invited_by_id"
    t.index ["team_id", "email_address"], name: "index_invitations_on_team_id_and_email_address", unique: true
  end

  create_table "memberships", force: :cascade do |t|
    t.bigint "team_id", null: false
    t.bigint "user_id", null: false
    t.string "role", default: "member", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["team_id", "user_id"], name: "index_memberships_on_team_id_and_user_id", unique: true
    t.index ["user_id"], name: "index_memberships_on_user_id"
  end

  create_table "organizations", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "overlaps", force: :cascade do |t|
    t.bigint "ticket_id", null: false
    t.bigint "other_ticket_id", null: false
    t.float "score", null: false
    t.string "status", default: "open", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["other_ticket_id"], name: "index_overlaps_on_other_ticket_id"
    t.index ["status", "score", "id"], name: "index_overlaps_on_status_and_score_and_id"
    t.index ["ticket_id", "other_ticket_id"], name: "index_overlaps_on_ticket_id_and_other_ticket_id", unique: true
    t.index ["ticket_id"], name: "index_overlaps_on_ticket_id"
    t.check_constraint "ticket_id < other_ticket_id", name: "overlaps_ticket_order"
  end

  create_table "project_teams", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.bigint "team_id", null: false
    t.string "access", default: "editor", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["project_id", "team_id"], name: "index_project_teams_on_project_id_and_team_id", unique: true
    t.index ["project_id"], name: "index_project_teams_on_project_id"
    t.index ["team_id"], name: "index_project_teams_on_team_id"
  end

  create_table "projects", force: :cascade do |t|
    t.bigint "team_id", null: false
    t.string "name", null: false
    t.text "description", default: "", null: false
    t.datetime "archived_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["team_id", "archived_at"], name: "index_projects_on_team_id_and_archived_at"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_sessions_on_created_at"
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "teams", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "organization_id", null: false
    t.index ["organization_id"], name: "index_teams_on_organization_id"
  end

  create_table "ticket_links", force: :cascade do |t|
    t.bigint "from_ticket_id", null: false
    t.bigint "to_ticket_id", null: false
    t.string "kind", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["from_ticket_id", "to_ticket_id", "kind"], name: "index_ticket_links_on_from_ticket_id_and_to_ticket_id_and_kind", unique: true
    t.index ["from_ticket_id"], name: "index_ticket_links_on_from_ticket_id"
    t.index ["to_ticket_id"], name: "index_ticket_links_on_to_ticket_id"
  end

  create_table "tickets", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.bigint "column_id", null: false
    t.bigint "assignee_id"
    t.string "title", null: false
    t.text "description", default: "", null: false
    t.string "priority", default: "medium", null: false
    t.date "due_on"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "position", null: false
    t.integer "comments_count", default: 0, null: false
    t.bigint "team_id", null: false
    t.index ["assignee_id"], name: "index_tickets_on_assignee_id"
    t.index ["column_id", "position"], name: "index_tickets_on_column_id_and_position", unique: true
    t.index ["column_id"], name: "index_tickets_on_column_id"
    t.index ["description"], name: "index_tickets_on_description_trgm", opclass: :gin_trgm_ops, using: :gin
    t.index ["project_id", "column_id", "position"], name: "index_tickets_on_project_id_and_column_id_and_position"
    t.index ["team_id"], name: "index_tickets_on_team_id"
    t.index ["title"], name: "index_tickets_on_title_trgm", opclass: :gin_trgm_ops, using: :gin
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  add_foreign_key "columns", "projects"
  add_foreign_key "comments", "tickets", on_delete: :cascade
  add_foreign_key "comments", "users"
  add_foreign_key "invitations", "teams"
  add_foreign_key "invitations", "users", column: "invited_by_id"
  add_foreign_key "memberships", "teams"
  add_foreign_key "memberships", "users"
  add_foreign_key "overlaps", "tickets", column: "other_ticket_id", on_delete: :cascade
  add_foreign_key "overlaps", "tickets", on_delete: :cascade
  add_foreign_key "project_teams", "projects"
  add_foreign_key "project_teams", "teams"
  add_foreign_key "projects", "teams"
  add_foreign_key "sessions", "users"
  add_foreign_key "teams", "organizations"
  add_foreign_key "ticket_links", "tickets", column: "from_ticket_id", on_delete: :cascade
  add_foreign_key "ticket_links", "tickets", column: "to_ticket_id", on_delete: :cascade
  add_foreign_key "tickets", "columns"
  add_foreign_key "tickets", "projects"
  add_foreign_key "tickets", "teams"
  add_foreign_key "tickets", "users", column: "assignee_id", on_delete: :nullify
end
