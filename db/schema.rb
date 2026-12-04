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

ActiveRecord::Schema[8.1].define(version: 2026_12_04_120000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "accounts", force: :cascade do |t|
    t.string "account_type", null: false
    t.datetime "created_at", null: false
    t.bigint "created_by_id", null: false
    t.string "currency", default: "INR", null: false
    t.string "name", null: false
    t.decimal "opening_balance", precision: 19, scale: 4, default: "0.0", null: false
    t.bigint "organization_id", null: false
    t.string "status", default: "UNDER_REVIEW", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_id"], name: "index_accounts_on_created_by_id"
    t.index ["organization_id", "status"], name: "index_accounts_on_organization_id_and_status"
    t.index ["organization_id"], name: "index_accounts_on_organization_id"
    t.index ["status"], name: "index_accounts_on_status"
  end

  create_table "audit_logs", force: :cascade do |t|
    t.string "action", null: false
    t.bigint "actor_id"
    t.bigint "auditable_id", null: false
    t.string "auditable_type", null: false
    t.jsonb "changeset", default: {}, null: false
    t.datetime "created_at", null: false
    t.string "ip"
    t.bigint "organization_id", null: false
    t.index ["actor_id"], name: "index_audit_logs_on_actor_id"
    t.index ["auditable_type", "auditable_id"], name: "index_audit_logs_on_auditable"
    t.index ["organization_id", "created_at"], name: "index_audit_logs_on_organization_id_and_created_at"
    t.index ["organization_id"], name: "index_audit_logs_on_organization_id"
  end

  create_table "counterparties", force: :cascade do |t|
    t.string "account_number", null: false
    t.string "bank_name", null: false
    t.datetime "created_at", null: false
    t.bigint "created_by_id", null: false
    t.string "currency", default: "INR", null: false
    t.string "ifsc", null: false
    t.string "kind", null: false
    t.string "name", null: false
    t.bigint "organization_id", null: false
    t.jsonb "pending_bank_details"
    t.string "status", default: "UNDER_REVIEW", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_id"], name: "index_counterparties_on_created_by_id"
    t.index ["organization_id", "status"], name: "index_counterparties_on_organization_id_and_status"
    t.index ["organization_id"], name: "index_counterparties_on_organization_id"
  end

  create_table "organizations", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
  end

  create_table "payments", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.decimal "amount", precision: 19, scale: 4, null: false
    t.bigint "counterparty_id", null: false
    t.datetime "created_at", null: false
    t.bigint "created_by_id", null: false
    t.string "currency", default: "INR", null: false
    t.string "description"
    t.bigint "organization_id", null: false
    t.date "payment_date", null: false
    t.string "reference", null: false
    t.string "status", default: "PENDING", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_payments_on_account_id"
    t.index ["counterparty_id"], name: "index_payments_on_counterparty_id"
    t.index ["created_by_id"], name: "index_payments_on_created_by_id"
    t.index ["organization_id", "reference"], name: "index_payments_on_organization_id_and_reference", unique: true
    t.index ["organization_id", "status"], name: "index_payments_on_organization_id_and_status"
    t.index ["organization_id"], name: "index_payments_on_organization_id"
  end

  create_table "tasks", force: :cascade do |t|
    t.string "action", null: false
    t.bigint "checker_id"
    t.text "comment"
    t.datetime "created_at", null: false
    t.bigint "maker_id", null: false
    t.string "status", default: "PENDING", null: false
    t.bigint "taskable_id", null: false
    t.string "taskable_type", null: false
    t.datetime "updated_at", null: false
    t.index ["checker_id"], name: "index_tasks_on_checker_id"
    t.index ["maker_id"], name: "index_tasks_on_maker_id"
    t.index ["status", "created_at"], name: "index_tasks_on_status_and_created_at"
    t.index ["status"], name: "index_tasks_on_status"
    t.index ["taskable_type", "taskable_id"], name: "index_tasks_on_taskable"
  end

  create_table "transactions", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "activated_at"
    t.decimal "balance", precision: 19, scale: 4
    t.string "category", null: false
    t.datetime "created_at", null: false
    t.decimal "credit", precision: 19, scale: 4, default: "0.0", null: false
    t.string "currency", default: "INR", null: false
    t.decimal "debit", precision: 19, scale: 4, default: "0.0", null: false
    t.string "description"
    t.bigint "payment_id"
    t.string "reference_id", limit: 100, null: false
    t.string "status", default: "PENDING", null: false
    t.date "transaction_date", null: false
    t.string "transaction_type", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "activated_at"], name: "idx_transactions_account_activated_at"
    t.index ["account_id", "status"], name: "idx_transactions_status"
    t.index ["account_id", "transaction_date"], name: "idx_transactions_account_date"
    t.index ["account_id"], name: "index_transactions_on_account_id"
    t.index ["payment_id"], name: "index_transactions_on_payment_id", unique: true
    t.index ["reference_id"], name: "idx_transactions_reference", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.bigint "organization_id", null: false
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.string "role", default: "maker", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["organization_id"], name: "index_users_on_organization_id"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["role"], name: "index_users_on_role"
  end

  add_foreign_key "accounts", "organizations"
  add_foreign_key "accounts", "users", column: "created_by_id"
  add_foreign_key "audit_logs", "organizations"
  add_foreign_key "audit_logs", "users", column: "actor_id"
  add_foreign_key "counterparties", "organizations"
  add_foreign_key "counterparties", "users", column: "created_by_id"
  add_foreign_key "payments", "accounts"
  add_foreign_key "payments", "counterparties"
  add_foreign_key "payments", "organizations"
  add_foreign_key "payments", "users", column: "created_by_id"
  add_foreign_key "tasks", "users", column: "checker_id"
  add_foreign_key "tasks", "users", column: "maker_id"
  add_foreign_key "transactions", "accounts"
  add_foreign_key "transactions", "payments"
  add_foreign_key "users", "organizations"
end
