# ==================== Entry Model ====================
# Represents a single debit or credit entry in a transaction
# Entries are immutable and belong to a transaction
# A transaction must have balanced entries (sum of debits = sum of credits)

class Entry < ApplicationRecord
  tenant_scoped!

  belongs_to :ledger_transaction, class_name: 'Ledger::Transaction', foreign_key: 'ledger_transaction_id'
  belongs_to :account

  validates :debit_amount, :credit_amount, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :account_id, presence: true

  # Guard against updates - entries are immutable
  before_update :prevent_update
  before_destroy :prevent_destroy

  # Ensure either debit or credit is > 0, but not both
  validate :exactly_one_amount_present

  scope :debits, -> { where("debit_amount > 0") }
  scope :credits, -> { where("credit_amount > 0") }

  # Total amount (debit or credit)
  def amount
    (debit_amount || 0) + (credit_amount || 0)
  end

  # Is this a debit entry?
  def debit?
    debit_amount.to_i > 0
  end

  # Is this a credit entry?
  def credit?
    credit_amount.to_i > 0
  end

  private

  def prevent_update
    if persisted? && changed?
      errors.add(:base, "Entries are immutable and cannot be updated")
      throw :abort
    end
  end

  def prevent_destroy
    errors.add(:base, "Entries cannot be deleted once created")
    throw :abort
  end

  def exactly_one_amount_present
    count = [(debit_amount || 0) > 0 ? 1 : 0, (credit_amount || 0) > 0 ? 1 : 0].sum
    if count != 1
      errors.add(:base, "Entry must have either a debit or credit amount, not both")
    end
  end
end
