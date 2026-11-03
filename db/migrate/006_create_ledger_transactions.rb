class CreateLedgerTransactions < ActiveRecord::Migration[7.2]
  def change
    create_table :ledger_transactions, id: :uuid do |t|
      t.uuid :tenant_id, null: false
      t.date :date, null: false
      t.string :reference, null: false
      t.string :description, null: false
      t.string :status, null: false, default: 'draft'
      t.text :rejection_reason
      t.timestamp :posted_at
      t.timestamp :approved_at
      t.timestamp :rejected_at
      t.timestamp :created_at, null: false
      t.timestamp :updated_at, null: false
    end

    add_index :ledger_transactions, [:tenant_id, :reference], unique: true
    add_index :ledger_transactions, :tenant_id
    add_index :ledger_transactions, :date
    add_index :ledger_transactions, :status
    add_index :ledger_transactions, :created_at
    add_foreign_key :ledger_transactions, :tenants, on_delete: :cascade
  end
end
