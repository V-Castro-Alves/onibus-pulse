class CreateAssistantMessages < ActiveRecord::Migration[8.1]
  def change
    create_table :assistant_messages do |t|
      t.string :role, null: false
      t.text :content, null: false

      t.timestamps
    end

    add_index :assistant_messages, :created_at
  end
end
