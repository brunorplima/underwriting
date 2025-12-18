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

ActiveRecord::Schema[7.1].define(version: 2025_12_18_063352) do
  create_table "businesses", force: :cascade do |t|
    t.string "name"
    t.string "email"
    t.decimal "annual_revenue"
    t.integer "years_in_operation"
    t.string "industry"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "funding_applications", force: :cascade do |t|
    t.integer "business_id", null: false
    t.decimal "requested_amount"
    t.string "status"
    t.string "purpose"
    t.datetime "submitted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["business_id"], name: "index_funding_applications_on_business_id"
  end

  create_table "funding_offers", force: :cascade do |t|
    t.integer "funding_application_id", null: false
    t.decimal "offered_amount"
    t.decimal "factor_rate"
    t.integer "term_weeks"
    t.decimal "weekly_payment"
    t.decimal "total_payback"
    t.string "status"
    t.datetime "expires_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["funding_application_id"], name: "index_funding_offers_on_funding_application_id"
  end

  create_table "payments", force: :cascade do |t|
    t.integer "funding_application_id", null: false
    t.decimal "amount"
    t.date "payment_date"
    t.string "payment_method"
    t.string "reference_number"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["funding_application_id"], name: "index_payments_on_funding_application_id"
  end

  create_table "status_transitions", force: :cascade do |t|
    t.integer "funding_application_id", null: false
    t.string "from_status"
    t.string "to_status"
    t.string "transitioned_by"
    t.text "notes"
    t.datetime "transitioned_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["funding_application_id"], name: "index_status_transitions_on_funding_application_id"
  end

  add_foreign_key "funding_applications", "businesses"
  add_foreign_key "funding_offers", "funding_applications"
  add_foreign_key "payments", "funding_applications"
  add_foreign_key "status_transitions", "funding_applications"
end
