class CreatePois < ActiveRecord::Migration[8.1]
  def change
    create_table :pois do |t|
      t.string :osm_type, null: false # node, way, relation
      t.bigint :osm_id, null: false
      t.string :category, null: false
      t.string :name
      t.decimal :lat, precision: 10, scale: 7, null: false
      t.decimal :lon, precision: 10, scale: 7, null: false
      t.json :tags
      t.timestamps
    end
    add_index :pois, [:osm_type, :osm_id], unique: true
    add_index :pois, :category
  end
end
