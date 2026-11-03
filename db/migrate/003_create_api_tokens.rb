class CreateApiTokens < ActiveRecord::Migration[7.2]
  def change
    create_table :api_tokens, id: :uuid do |t|
      t.uuid :user_id, null: false
      t.string :token, null: false
      t.string :name, null: false
      t.timestamp :expires_at
      t.timestamp :revoked_at
      t.timestamp :last_used_at
      t.timestamp :created_at, null: false
      t.timestamp :updated_at, null: false
    end

    add_index :api_tokens, :token, unique: true
    add_index :api_tokens, :user_id
    add_index :api_tokens, :revoked_at
    add_foreign_key :api_tokens, :users, on_delete: :cascade
  end
end
