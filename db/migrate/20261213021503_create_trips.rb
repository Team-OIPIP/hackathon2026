class CreateTrips < ActiveRecord::Migration[8.1]
  def change
    create_table :trips do |t|
      t.references :region, null: false, foreign_key: true
      t.string :gtfs_trip_id, null: false
      t.string :route_name
      t.string :service_type, null: false, default: "weekday"

      t.timestamps
    end

    add_index :trips, [ :region_id, :gtfs_trip_id ], unique: true
    add_index :trips, [ :region_id, :service_type ]
  end
end
