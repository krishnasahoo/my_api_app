class CreateAnalyticsEvents < ActiveRecord::Migration[7.2]
  def change
    create_table :analytics_events, id: :uuid do |t|
      t.uuid :tenant_id, null: false
      t.string :event_type, null: false
      t.uuid :user_id
      t.jsonb :metadata, default: {}, null: false
      t.timestamp :recorded_at, null: false
      t.timestamp :created_at, null: false
      t.timestamp :updated_at, null: false
    end

    add_index :analytics_events, :tenant_id
    add_index :analytics_events, :event_type
    add_index :analytics_events, :user_id
    add_index :analytics_events, :recorded_at
    add_index :analytics_events, [:tenant_id, :event_type, :recorded_at]
    add_foreign_key :analytics_events, :tenants, on_delete: :cascade
  end
end
