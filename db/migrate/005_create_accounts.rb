class CreateAccounts < ActiveRecord::Migration[7.2]
  def change
    create_table :accounts, id: :uuid do |t|
      t.uuid :tenant_id, null: false
      t.string :number, null: false
      t.string :name, null: false
      t.string :description
      t.string :account_type, null: false
      t.string :status, null: false, default: 'active'
      t.timestamp :created_at, null: false
      t.timestamp :updated_at, null: false
    end

    add_index :accounts, [:tenant_id, :number], unique: true
    add_index :accounts, :tenant_id
    add_index :accounts, :account_type
    add_index :accounts, :status
    add_foreign_key :accounts, :tenants, on_delete: :cascade
  end
end
