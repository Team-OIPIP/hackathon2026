class CreateStopTimes < ActiveRecord::Migration[8.1]
  def change
    create_table :stop_times do |t|
      t.references :trip, null: false, foreign_key: true
      t.references :stop, null: false, foreign_key: true
      t.integer :stop_sequence, null: false
      t.integer :arrival_sec, null: false
      t.integer :departure_sec, null: false
    end

    add_index :stop_times, [ :trip_id, :stop_sequence ], unique: true
    add_index :stop_times, [ :stop_id, :departure_sec ]
  end
end
