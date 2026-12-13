class CreateStops < ActiveRecord::Migration[8.1]
  def change
    create_table :stops do |t|
      t.references :region, null: false, foreign_key: true
      t.string :gtfs_stop_id, null: false
      t.string :name, null: false
      t.float :lat, null: false
      t.float :lng, null: false
      t.string :transport_type, null: false, default: "bus"

      t.timestamps
    end

    add_index :stops, [ :region_id, :gtfs_stop_id ], unique: true
  end
end
