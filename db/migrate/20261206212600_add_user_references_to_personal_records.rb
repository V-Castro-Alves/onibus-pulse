class AddUserReferencesToPersonalRecords < ActiveRecord::Migration[8.1]
  def change
    add_reference :commute_watches, :user, foreign_key: true
    add_reference :push_subscriptions, :user, foreign_key: true
    add_reference :assistant_messages, :user, foreign_key: true
  end
end
