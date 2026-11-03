class CreateProjects < ActiveRecord::Migration[7.2]
  def change
    create_table :projects, id: :uuid do |t|
      t.uuid :tenant_id, null: false
      t.string :name, null: false
      t.string :slug, null: false
      t.text :description
      t.string :status, null: false, default: 'active'
      t.string :api_key
      t.timestamp :created_at, null: false
      t.timestamp :updated_at, null: false
    end

    add_index :projects, [:tenant_id, :slug], unique: true
    add_index :projects, :tenant_id
    add_index :projects, :status
    add_foreign_key :projects, :tenants, on_delete: :cascade
  end
end
