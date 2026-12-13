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

ActiveRecord::Schema[8.1].define(version: 2026_12_13_021505) do
  create_table "pois", force: :cascade do |t|
    t.integer "region_id", null: false
    t.string "osm_id", null: false
    t.string "name", null: false
    t.string "category", null: false
    t.float "lat", null: false
    t.float "lng", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["region_id", "category"], name: "index_pois_on_region_id_and_category"
    t.index ["region_id", "osm_id"], name: "index_pois_on_region_id_and_osm_id", unique: true
    t.index ["region_id"], name: "index_pois_on_region_id"
  end

  create_table "regions", force: :cascade do |t|
    t.string "code", null: false
    t.string "name", null: false
    t.float "center_lat", null: false
    t.float "center_lng", null: false
    t.integer "default_zoom", default: 13, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_regions_on_code", unique: true
  end

  create_table "stop_times", force: :cascade do |t|
    t.integer "trip_id", null: false
    t.integer "stop_id", null: false
    t.integer "stop_sequence", null: false
    t.integer "arrival_sec", null: false
    t.integer "departure_sec", null: false
    t.index ["stop_id", "departure_sec"], name: "index_stop_times_on_stop_id_and_departure_sec"
    t.index ["stop_id"], name: "index_stop_times_on_stop_id"
    t.index ["trip_id", "stop_sequence"], name: "index_stop_times_on_trip_id_and_stop_sequence", unique: true
    t.index ["trip_id"], name: "index_stop_times_on_trip_id"
  end

  create_table "stops", force: :cascade do |t|
    t.integer "region_id", null: false
    t.string "gtfs_stop_id", null: false
    t.string "name", null: false
    t.float "lat", null: false
    t.float "lng", null: false
    t.string "transport_type", default: "bus", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["region_id", "gtfs_stop_id"], name: "index_stops_on_region_id_and_gtfs_stop_id", unique: true
    t.index ["region_id"], name: "index_stops_on_region_id"
  end

  create_table "trips", force: :cascade do |t|
    t.integer "region_id", null: false
    t.string "gtfs_trip_id", null: false
    t.string "route_name"
    t.string "service_type", default: "weekday", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["region_id", "gtfs_trip_id"], name: "index_trips_on_region_id_and_gtfs_trip_id", unique: true
    t.index ["region_id", "service_type"], name: "index_trips_on_region_id_and_service_type"
    t.index ["region_id"], name: "index_trips_on_region_id"
  end

  add_foreign_key "pois", "regions"
  add_foreign_key "stop_times", "stops"
  add_foreign_key "stop_times", "trips"
  add_foreign_key "stops", "regions"
  add_foreign_key "trips", "regions"
end
