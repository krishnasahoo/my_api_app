class CreateTenants < ActiveRecord::Migration[7.2]
  def change
    create_table :tenants, id: :uuid do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.string :status, null: false, default: 'active'
      t.string :api_key, null: false
      t.text :description
      t.jsonb :metadata, default: {}, null: false
      t.timestamp :created_at, null: false
      t.timestamp :updated_at, null: false
    end

    add_index :tenants, :name, unique: true
    add_index :tenants, :slug, unique: true
    add_index :tenants, :api_key, unique: true
    add_index :tenants, :status
  end
end
