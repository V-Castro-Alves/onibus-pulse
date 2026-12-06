class CreateCommuteWatches < ActiveRecord::Migration[8.1]
  def change
    create_table :commute_watches do |t|
      t.string :label, null: false
      t.string :route_id, null: false
      t.string :route_name
      t.string :shape_id, null: false
      t.string :direction_headsign
      t.string :stop_id, null: false
      t.string :stop_name
      t.string :target_time, null: false
      t.string :days_of_week, null: false, default: "1,2,3,4,5"
      t.integer :window_minutes, null: false, default: 30
      t.integer :notify_before_minutes, null: false, default: 15
      t.boolean :active, null: false, default: true
      t.string :last_notified_trip_id
      t.datetime :last_notified_at

      t.timestamps
    end

    add_index :commute_watches, [ :route_id, :shape_id, :stop_id ]
    add_index :commute_watches, :active
  end
end
