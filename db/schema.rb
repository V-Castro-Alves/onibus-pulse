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

ActiveRecord::Schema[8.1].define(version: 2026_12_06_195500) do
  create_table "assistant_messages", force: :cascade do |t|
    t.string "role", null: false
    t.text "content", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_assistant_messages_on_created_at"
  end

  create_table "commute_watches", force: :cascade do |t|
    t.string "label", null: false
    t.string "route_id", null: false
    t.string "route_name"
    t.string "shape_id", null: false
    t.string "direction_headsign"
    t.string "stop_id", null: false
    t.string "stop_name"
    t.string "target_time", null: false
    t.string "days_of_week", default: "1,2,3,4,5", null: false
    t.integer "window_minutes", default: 30, null: false
    t.integer "notify_before_minutes", default: 15, null: false
    t.boolean "active", default: true, null: false
    t.string "last_notified_trip_id"
    t.datetime "last_notified_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "last_notified_delay_seconds"
    t.index ["active"], name: "index_commute_watches_on_active"
    t.index ["route_id", "shape_id", "stop_id"], name: "index_commute_watches_on_route_id_and_shape_id_and_stop_id"
  end

  create_table "push_subscriptions", force: :cascade do |t|
    t.string "endpoint", null: false
    t.string "p256dh_key", null: false
    t.string "auth_key", null: false
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["endpoint"], name: "index_push_subscriptions_on_endpoint", unique: true
  end
end
