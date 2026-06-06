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

ActiveRecord::Schema[8.1].define(version: 2026_06_06_000003) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "incident_edits", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.jsonb "diff", default: {}, null: false
    t.string "editor_id", null: false
    t.bigint "incident_id", null: false
    t.datetime "updated_at", null: false
    t.index ["incident_id", "created_at"], name: "index_incident_edits_on_incident_id_and_created_at"
    t.index ["incident_id"], name: "index_incident_edits_on_incident_id"
  end

  create_table "incidents", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "creator", null: false
    t.text "description"
    t.datetime "resolved_at"
    t.string "severity"
    t.string "slack_channel_id"
    t.string "status", default: "declared", null: false
    t.boolean "test", default: false, null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
  end

  add_foreign_key "incident_edits", "incidents"
end
