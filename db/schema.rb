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

ActiveRecord::Schema[7.2].define(version: 2025_08_28_213255) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pgcrypto"
  enable_extension "plpgsql"

  create_table "active_storage_attachments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.uuid "record_id", null: false
    t.uuid "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "bookings", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "student_id", null: false
    t.uuid "teacher_profile_id", null: false
    t.datetime "scheduled_at", null: false
    t.integer "duration_minutes", null: false
    t.integer "status", default: 0, null: false
    t.text "notes"
    t.text "teacher_notes"
    t.text "decline_reason"
    t.integer "price_cents"
    t.string "time_zone", null: false
    t.string "google_calendar_event_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "bundle_purchase_id"
    t.uuid "teacher_availability_id"
    t.index ["bundle_purchase_id"], name: "index_bookings_on_bundle_purchase_id"
    t.index ["google_calendar_event_id"], name: "index_bookings_on_google_calendar_event_id"
    t.index ["scheduled_at"], name: "index_bookings_on_scheduled_at"
    t.index ["status"], name: "index_bookings_on_status"
    t.index ["student_id", "status"], name: "index_bookings_on_student_id_and_status"
    t.index ["student_id"], name: "index_bookings_on_student_id"
    t.index ["teacher_availability_id", "status"], name: "index_bookings_on_teacher_availability_id_and_status"
    t.index ["teacher_availability_id"], name: "index_bookings_on_teacher_availability_id"
    t.index ["teacher_profile_id", "status"], name: "index_bookings_on_teacher_profile_id_and_status"
    t.index ["teacher_profile_id"], name: "index_bookings_on_teacher_profile_id"
  end

  create_table "bundle_credit_balances", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "profile_id", null: false
    t.uuid "bundle_purchase_id", null: false
    t.integer "credits_remaining", default: 0, null: false
    t.integer "credits_purchased", null: false
    t.datetime "purchased_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["bundle_purchase_id"], name: "index_bundle_credit_balances_on_bundle_purchase_id"
    t.index ["profile_id", "credits_remaining"], name: "idx_on_profile_id_credits_remaining_20a91169c8"
    t.index ["profile_id"], name: "index_bundle_credit_balances_on_profile_id"
    t.index ["purchased_at"], name: "index_bundle_credit_balances_on_purchased_at"
  end

  create_table "bundle_purchases", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "profile_id", null: false
    t.uuid "bundle_id", null: false
    t.datetime "purchased_at", null: false
    t.integer "credits_received", null: false
    t.integer "status", default: 0, null: false
    t.string "payment_reference"
    t.decimal "amount_paid", precision: 10, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["bundle_id", "status"], name: "index_bundle_purchases_on_bundle_id_and_status"
    t.index ["bundle_id"], name: "index_bundle_purchases_on_bundle_id"
    t.index ["profile_id", "status"], name: "index_bundle_purchases_on_profile_id_and_status"
    t.index ["profile_id"], name: "index_bundle_purchases_on_profile_id"
    t.index ["purchased_at"], name: "index_bundle_purchases_on_purchased_at"
    t.index ["status"], name: "index_bundle_purchases_on_status"
  end

  create_table "bundles", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.integer "duration_value", null: false
    t.string "duration_unit", null: false
    t.decimal "price", precision: 10, scale: 2, null: false
    t.text "description"
    t.uuid "profile_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "credits", default: 1, null: false
    t.text "instruments"
    t.index ["credits"], name: "index_bundles_on_credits"
    t.index ["duration_unit"], name: "index_bundles_on_duration_unit"
    t.index ["instruments"], name: "index_bundles_on_instruments"
    t.index ["price"], name: "index_bundles_on_price"
    t.index ["profile_id"], name: "index_bundles_on_profile_id"
  end

  create_table "credit_transactions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "profile_id", null: false
    t.integer "amount", null: false
    t.integer "transaction_type", null: false
    t.string "description", null: false
    t.uuid "bundle_purchase_id"
    t.uuid "booking_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "bundle_credit_balance_id", null: false
    t.index ["booking_id"], name: "index_credit_transactions_on_booking_id"
    t.index ["bundle_credit_balance_id"], name: "index_credit_transactions_on_bundle_credit_balance_id"
    t.index ["bundle_purchase_id"], name: "index_credit_transactions_on_bundle_purchase_id"
    t.index ["created_at"], name: "index_credit_transactions_on_created_at"
    t.index ["profile_id", "transaction_type"], name: "index_credit_transactions_on_profile_id_and_transaction_type"
    t.index ["profile_id"], name: "index_credit_transactions_on_profile_id"
    t.index ["transaction_type"], name: "index_credit_transactions_on_transaction_type"
  end

  create_table "google_calendar_integrations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "calendar_owner_type", null: false
    t.uuid "calendar_owner_id", null: false
    t.string "google_calendar_id", null: false
    t.string "google_access_token", null: false
    t.string "google_refresh_token", null: false
    t.datetime "token_expires_at", null: false
    t.boolean "is_active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "google_email"
    t.index ["calendar_owner_type", "calendar_owner_id"], name: "index_google_calendar_integrations_on_calendar_owner"
    t.index ["calendar_owner_type", "calendar_owner_id"], name: "index_google_calendar_integrations_on_owner", unique: true
    t.index ["is_active"], name: "index_google_calendar_integrations_on_is_active"
    t.index ["token_expires_at"], name: "index_google_calendar_integrations_on_token_expires_at"
  end

  create_table "profiles", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.integer "profile_type", null: false
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "email", null: false
    t.string "phone_number"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "street_address"
    t.string "city"
    t.string "state"
    t.string "zip_code"
    t.text "intro_paragraph"
    t.boolean "online_lessons", default: false, null: false
    t.string "instruments_taught", default: [], null: false, array: true
    t.string "age_groups_taught", default: [], null: false, array: true
    t.jsonb "teaching_availability", default: [], null: false
    t.text "introduction"
    t.text "teaching_method"
    t.integer "discovery", default: 0, null: false
    t.index ["discovery"], name: "index_profiles_on_discovery"
    t.index ["user_id"], name: "index_profiles_on_user_id"
  end

  create_table "students", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.string "jti", null: false
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.uuid "profile_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.date "date_of_birth"
    t.string "instruments_of_interest", default: [], array: true
    t.integer "playing_level"
    t.json "preferred_class_times"
    t.text "learning_goals"
    t.string "time_zone"
    t.index ["email"], name: "index_students_on_email", unique: true
    t.index ["instruments_of_interest"], name: "index_students_on_instruments_of_interest", using: :gin
    t.index ["jti"], name: "index_students_on_jti", unique: true
    t.index ["profile_id"], name: "index_students_on_profile_id"
    t.index ["reset_password_token"], name: "index_students_on_reset_password_token", unique: true
  end

  create_table "teacher_availabilities", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "teacher_profile_id", null: false
    t.datetime "start_time", null: false
    t.datetime "end_time", null: false
    t.boolean "is_recurring", default: false, null: false
    t.jsonb "recurrence_pattern", default: {}, null: false
    t.integer "max_bookings", default: 1, null: false
    t.integer "status", default: 0, null: false
    t.string "google_calendar_event_id"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["google_calendar_event_id"], name: "index_teacher_availabilities_on_google_calendar_event_id"
    t.index ["start_time", "end_time"], name: "index_teacher_availabilities_on_start_time_and_end_time"
    t.index ["status"], name: "index_teacher_availabilities_on_status"
    t.index ["teacher_profile_id", "status"], name: "index_teacher_availabilities_on_teacher_profile_id_and_status"
    t.index ["teacher_profile_id"], name: "index_teacher_availabilities_on_teacher_profile_id"
  end

  create_table "users", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.string "jti", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["jti"], name: "index_users_on_jti", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "bookings", "bundle_purchases"
  add_foreign_key "bookings", "profiles", column: "teacher_profile_id"
  add_foreign_key "bookings", "students"
  add_foreign_key "bookings", "teacher_availabilities"
  add_foreign_key "bundle_credit_balances", "bundle_purchases"
  add_foreign_key "bundle_credit_balances", "profiles"
  add_foreign_key "bundle_purchases", "bundles"
  add_foreign_key "bundle_purchases", "profiles"
  add_foreign_key "bundles", "profiles"
  add_foreign_key "credit_transactions", "bookings"
  add_foreign_key "credit_transactions", "bundle_credit_balances"
  add_foreign_key "credit_transactions", "bundle_purchases"
  add_foreign_key "credit_transactions", "profiles"
  add_foreign_key "profiles", "users"
  add_foreign_key "students", "profiles"
  add_foreign_key "teacher_availabilities", "profiles", column: "teacher_profile_id"
end
