class CreateUsers < ActiveRecord::Migration[7.2]
  def change
    create_table :users, id: :uuid do |t|
      # Tenant association
      t.uuid :tenant_id, null: false
      
      # User information
      t.string :email, null: false
      t.string :first_name, null: false
      t.string :last_name, null: false
      t.string :password_digest, null: false
      
      # Role and status
      t.string :role, null: false, default: 'member'
      t.string :status, null: false, default: 'active'
      
      # Audit fields
      t.timestamp :last_login_at
      t.timestamp :created_at, null: false
      t.timestamp :updated_at, null: false
    end

    add_index :users, [:tenant_id, :email], unique: true
    add_index :users, :tenant_id
    add_index :users, :role
    add_index :users, :status
    add_foreign_key :users, :tenants, on_delete: :cascade
  end
end
