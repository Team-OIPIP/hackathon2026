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

ActiveRecord::Schema[8.1].define(version: 2026_12_13_024624) do
  create_table "gtfs_agencies", force: :cascade do |t|
    t.string "agency_id", null: false
    t.string "name", null: false
    t.string "url"
    t.string "timezone"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["agency_id"], name: "index_gtfs_agencies_on_agency_id", unique: true
  end

  create_table "gtfs_routes", force: :cascade do |t|
    t.string "route_id", null: false
    t.string "agency_id", null: false
    t.string "short_name"
    t.string "long_name"
    t.integer "route_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["agency_id"], name: "index_gtfs_routes_on_agency_id"
    t.index ["route_id"], name: "index_gtfs_routes_on_route_id", unique: true
  end

  create_table "gtfs_stop_times", force: :cascade do |t|
    t.string "trip_id", null: false
    t.string "arrival_time"
    t.string "departure_time"
    t.string "stop_id", null: false
    t.integer "stop_sequence", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["stop_id"], name: "index_gtfs_stop_times_on_stop_id"
    t.index ["trip_id", "stop_sequence"], name: "index_gtfs_stop_times_on_trip_id_and_stop_sequence"
  end

  create_table "gtfs_stops", force: :cascade do |t|
    t.string "stop_id", null: false
    t.string "code"
    t.string "name", null: false
    t.decimal "lat", precision: 10, scale: 7, null: false
    t.decimal "lon", precision: 10, scale: 7, null: false
    t.string "platform_code"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["stop_id"], name: "index_gtfs_stops_on_stop_id", unique: true
  end

  create_table "gtfs_trips", force: :cascade do |t|
    t.string "trip_id", null: false
    t.string "route_id", null: false
    t.string "service_id", null: false
    t.string "headsign"
    t.integer "direction_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["route_id"], name: "index_gtfs_trips_on_route_id"
    t.index ["trip_id"], name: "index_gtfs_trips_on_trip_id", unique: true
  end

  create_table "pois", force: :cascade do |t|
    t.string "osm_type", null: false
    t.bigint "osm_id", null: false
    t.string "category", null: false
    t.string "name"
    t.decimal "lat", precision: 10, scale: 7, null: false
    t.decimal "lon", precision: 10, scale: 7, null: false
    t.json "tags"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category"], name: "index_pois_on_category"
    t.index ["osm_type", "osm_id"], name: "index_pois_on_osm_type_and_osm_id", unique: true
  end
end
