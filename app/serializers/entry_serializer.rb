class EntrySerializer < ActiveModel::Serializer
  attributes :id, :account_id, :debit_amount, :credit_amount, :description, :created_at

  has_one :account, serializer: AccountSerializer
end
