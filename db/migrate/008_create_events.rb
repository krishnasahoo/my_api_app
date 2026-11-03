class CreateEvents < ActiveRecord::Migration[7.2]
  def change
    create_table :events, id: :uuid do |t|
      t.uuid :tenant_id, null: false
      t.uuid :project_id
      t.string :event_id, null: false
      t.string :external_id
      
      t.string :event_type, null: false
      t.jsonb :payload, default: {}, null: false
      t.jsonb :metadata, default: {}, null: false
      
      t.string :status, null: false, default: 'pending'
      t.integer :retry_count, default: 0
      t.text :error_message
      t.text :error_backtrace
      t.jsonb :processing_result
      
      t.timestamp :processed_at
      t.timestamp :failed_at
      t.timestamp :created_at, null: false
      t.timestamp :updated_at, null: false
    end

    add_index :events, :tenant_id
    add_index :events, :project_id
    add_index :events, :event_id, unique: true
    add_index :events, :external_id
    add_index :events, :event_type
    add_index :events, :status
    add_index :events, :created_at
    add_index :events, [:tenant_id, :status]
    add_foreign_key :events, :tenants, on_delete: :cascade
    add_foreign_key :events, :projects, on_delete: :nullify
  end
end
