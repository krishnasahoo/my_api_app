class AccountSerializer < ActiveModel::Serializer
  attributes :id, :number, :name, :description, :account_type, :status, :balance, :created_at

  def balance
    object.balance
  end
end
