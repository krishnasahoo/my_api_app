class CreateEntries < ActiveRecord::Migration[7.2]
  def change
    create_table :entries, id: :uuid do |t|
      t.uuid :tenant_id, null: false
      t.uuid :ledger_transaction_id, null: false
      t.uuid :account_id, null: false
      
      # Amounts stored as integers (in cents) to avoid floating point issues
      t.decimal :debit_amount, precision: 15, scale: 2, null: false, default: 0
      t.decimal :credit_amount, precision: 15, scale: 2, null: false, default: 0
      
      t.string :description
      t.timestamp :created_at, null: false
      t.timestamp :updated_at, null: false
    end

    add_index :entries, :tenant_id
    add_index :entries, :ledger_transaction_id
    add_index :entries, :account_id
    add_index :entries, [:ledger_transaction_id, :account_id]
    add_foreign_key :entries, :tenants, on_delete: :cascade
    add_foreign_key :entries, :ledger_transactions, on_delete: :cascade
    add_foreign_key :entries, :accounts, on_delete: :cascade
  end
end
