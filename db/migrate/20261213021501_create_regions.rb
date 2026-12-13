class CreateRegions < ActiveRecord::Migration[8.1]
  def change
    create_table :regions do |t|
      t.string :code, null: false
      t.string :name, null: false
      t.float :center_lat, null: false
      t.float :center_lng, null: false
      t.integer :default_zoom, null: false, default: 13

      t.timestamps
    end

    add_index :regions, :code, unique: true
  end
end
