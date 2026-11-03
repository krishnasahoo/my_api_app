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

ActiveRecord::Schema[7.2].define(version: 9) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "accounts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "tenant_id", null: false
    t.string "number", null: false
    t.string "name", null: false
    t.string "description"
    t.string "account_type", null: false
    t.string "status", default: "active", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_type"], name: "index_accounts_on_account_type"
    t.index ["status"], name: "index_accounts_on_status"
    t.index ["tenant_id", "number"], name: "index_accounts_on_tenant_id_and_number", unique: true
    t.index ["tenant_id"], name: "index_accounts_on_tenant_id"
  end

  create_table "analytics_events", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "tenant_id", null: false
    t.string "event_type", null: false
    t.uuid "user_id"
    t.jsonb "metadata", default: {}, null: false
    t.datetime "recorded_at", precision: nil, null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["event_type"], name: "index_analytics_events_on_event_type"
    t.index ["recorded_at"], name: "index_analytics_events_on_recorded_at"
    t.index ["tenant_id", "event_type", "recorded_at"], name: "idx_on_tenant_id_event_type_recorded_at_5910f072db"
    t.index ["tenant_id"], name: "index_analytics_events_on_tenant_id"
    t.index ["user_id"], name: "index_analytics_events_on_user_id"
  end

  create_table "api_tokens", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.string "token", null: false
    t.string "name", null: false
    t.datetime "expires_at", precision: nil
    t.datetime "revoked_at", precision: nil
    t.datetime "last_used_at", precision: nil
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["revoked_at"], name: "index_api_tokens_on_revoked_at"
    t.index ["token"], name: "index_api_tokens_on_token", unique: true
    t.index ["user_id"], name: "index_api_tokens_on_user_id"
  end

  create_table "entries", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "tenant_id", null: false
    t.uuid "ledger_transaction_id", null: false
    t.uuid "account_id", null: false
    t.decimal "debit_amount", precision: 15, scale: 2, default: "0.0", null: false
    t.decimal "credit_amount", precision: 15, scale: 2, default: "0.0", null: false
    t.string "description"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["account_id"], name: "index_entries_on_account_id"
    t.index ["ledger_transaction_id", "account_id"], name: "index_entries_on_ledger_transaction_id_and_account_id"
    t.index ["ledger_transaction_id"], name: "index_entries_on_ledger_transaction_id"
    t.index ["tenant_id"], name: "index_entries_on_tenant_id"
  end

  create_table "events", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "tenant_id", null: false
    t.uuid "project_id"
    t.string "event_id", null: false
    t.string "external_id"
    t.string "event_type", null: false
    t.jsonb "payload", default: {}, null: false
    t.jsonb "metadata", default: {}, null: false
    t.string "status", default: "pending", null: false
    t.integer "retry_count", default: 0
    t.text "error_message"
    t.text "error_backtrace"
    t.jsonb "processing_result"
    t.datetime "processed_at", precision: nil
    t.datetime "failed_at", precision: nil
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["created_at"], name: "index_events_on_created_at"
    t.index ["event_id"], name: "index_events_on_event_id", unique: true
    t.index ["event_type"], name: "index_events_on_event_type"
    t.index ["external_id"], name: "index_events_on_external_id"
    t.index ["project_id"], name: "index_events_on_project_id"
    t.index ["status"], name: "index_events_on_status"
    t.index ["tenant_id", "status"], name: "index_events_on_tenant_id_and_status"
    t.index ["tenant_id"], name: "index_events_on_tenant_id"
  end

  create_table "ledger_transactions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "tenant_id", null: false
    t.date "date", null: false
    t.string "reference", null: false
    t.string "description", null: false
    t.string "status", default: "draft", null: false
    t.text "rejection_reason"
    t.datetime "posted_at", precision: nil
    t.datetime "approved_at", precision: nil
    t.datetime "rejected_at", precision: nil
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["created_at"], name: "index_ledger_transactions_on_created_at"
    t.index ["date"], name: "index_ledger_transactions_on_date"
    t.index ["status"], name: "index_ledger_transactions_on_status"
    t.index ["tenant_id", "reference"], name: "index_ledger_transactions_on_tenant_id_and_reference", unique: true
    t.index ["tenant_id"], name: "index_ledger_transactions_on_tenant_id"
  end

  create_table "projects", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "tenant_id", null: false
    t.string "name", null: false
    t.string "slug", null: false
    t.text "description"
    t.string "status", default: "active", null: false
    t.string "api_key"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["status"], name: "index_projects_on_status"
    t.index ["tenant_id", "slug"], name: "index_projects_on_tenant_id_and_slug", unique: true
    t.index ["tenant_id"], name: "index_projects_on_tenant_id"
  end

  create_table "tenants", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.string "status", default: "active", null: false
    t.string "api_key", null: false
    t.text "description"
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["api_key"], name: "index_tenants_on_api_key", unique: true
    t.index ["name"], name: "index_tenants_on_name", unique: true
    t.index ["slug"], name: "index_tenants_on_slug", unique: true
    t.index ["status"], name: "index_tenants_on_status"
  end

  create_table "users", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "tenant_id", null: false
    t.string "email", null: false
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "password_digest", null: false
    t.string "role", default: "member", null: false
    t.string "status", default: "active", null: false
    t.datetime "last_login_at", precision: nil
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["role"], name: "index_users_on_role"
    t.index ["status"], name: "index_users_on_status"
    t.index ["tenant_id", "email"], name: "index_users_on_tenant_id_and_email", unique: true
    t.index ["tenant_id"], name: "index_users_on_tenant_id"
  end

  add_foreign_key "accounts", "tenants", on_delete: :cascade
  add_foreign_key "analytics_events", "tenants", on_delete: :cascade
  add_foreign_key "api_tokens", "users", on_delete: :cascade
  add_foreign_key "entries", "accounts", on_delete: :cascade
  add_foreign_key "entries", "ledger_transactions", on_delete: :cascade
  add_foreign_key "entries", "tenants", on_delete: :cascade
  add_foreign_key "events", "projects", on_delete: :nullify
  add_foreign_key "events", "tenants", on_delete: :cascade
  add_foreign_key "ledger_transactions", "tenants", on_delete: :cascade
  add_foreign_key "projects", "tenants", on_delete: :cascade
  add_foreign_key "users", "tenants", on_delete: :cascade
end
