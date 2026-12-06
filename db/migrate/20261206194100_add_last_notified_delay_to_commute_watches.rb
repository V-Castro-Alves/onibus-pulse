class AddLastNotifiedDelayToCommuteWatches < ActiveRecord::Migration[8.1]
  def change
    add_column :commute_watches, :last_notified_delay_seconds, :integer
  end
end
