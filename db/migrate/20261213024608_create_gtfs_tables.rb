class CreateGtfsTables < ActiveRecord::Migration[8.1]
  def change
    create_table :gtfs_agencies do |t|
      t.string :agency_id, null: false
      t.string :name, null: false
      t.string :url
      t.string :timezone
      t.timestamps
    end
    add_index :gtfs_agencies, :agency_id, unique: true

    create_table :gtfs_stops do |t|
      t.string :stop_id, null: false
      t.string :code
      t.string :name, null: false
      t.decimal :lat, precision: 10, scale: 7, null: false
      t.decimal :lon, precision: 10, scale: 7, null: false
      t.string :platform_code
      t.timestamps
    end
    add_index :gtfs_stops, :stop_id, unique: true

    create_table :gtfs_routes do |t|
      t.string :route_id, null: false
      t.string :agency_id, null: false
      t.string :short_name
      t.string :long_name
      t.integer :route_type
      t.timestamps
    end
    add_index :gtfs_routes, :route_id, unique: true
    add_index :gtfs_routes, :agency_id

    create_table :gtfs_trips do |t|
      t.string :trip_id, null: false
      t.string :route_id, null: false
      t.string :service_id, null: false
      t.string :headsign
      t.integer :direction_id
      t.timestamps
    end
    add_index :gtfs_trips, :trip_id, unique: true
    add_index :gtfs_trips, :route_id

    create_table :gtfs_stop_times do |t|
      t.string :trip_id, null: false
      t.string :arrival_time
      t.string :departure_time
      t.string :stop_id, null: false
      t.integer :stop_sequence, null: false
      t.timestamps
    end
    add_index :gtfs_stop_times, [:trip_id, :stop_sequence]
    add_index :gtfs_stop_times, :stop_id
  end
end