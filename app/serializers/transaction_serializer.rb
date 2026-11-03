class TransactionSerializer < ActiveModel::Serializer
  attributes :id, :date, :reference, :description, :status, :total_debits, :total_credits, :created_at

  def id
    object.id
  end

  def total_debits
    object.total_debits
  end

  def total_credits
    object.total_credits
  end
end
