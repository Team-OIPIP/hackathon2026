class AddUniqueIndexToPoisRegionIdAndOsmId < ActiveRecord::Migration[8.1]
  def change
    add_index :pois, %i[region_id osm_id], unique: true
  end
end
