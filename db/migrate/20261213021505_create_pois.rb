class CreatePois < ActiveRecord::Migration[8.1]
  def change
    create_table :pois do |t|
      t.references :region, null: false, foreign_key: true
      t.string :osm_id, null: false
      t.string :name, null: false
      t.string :category, null: false
      t.float :lat, null: false
      t.float :lng, null: false

      t.timestamps
    end

    add_index :pois, [ :region_id, :osm_id ], unique: true
    add_index :pois, [ :region_id, :category ]
  end
end
