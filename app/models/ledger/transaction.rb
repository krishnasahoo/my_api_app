# ==================== Transaction Model ====================
# Represents a balanced financial transaction (double-entry bookkeeping)
# All transactions must balance: sum(debits) == sum(credits)
# Transactions are immutable once approved

module Ledger
  class Transaction < ApplicationRecord
    tenant_scoped!

    self.table_name = 'ledger_transactions'

    belongs_to :tenant
    has_many :entries, class_name: '::Entry', dependent: :destroy, foreign_key: 'ledger_transaction_id'

    validates :date, presence: true
    validates :reference, presence: true, uniqueness: { scope: :tenant_id }
    validates :description, presence: true
    validates :status, inclusion: { in: %w[draft pending approved rejected] }

    enum :status, {
      draft: 'draft',
      pending: 'pending',
      approved: 'approved',
      rejected: 'rejected'
    }

    before_create :set_defaults
    before_destroy :check_not_approved

    # Get total debits and credits
    def total_debits
      entries.sum(:debit_amount)
    end

    def total_credits
      entries.sum(:credit_amount)
    end

    # Check if transaction is balanced
    def balanced?
      (total_debits - total_credits).abs < 0.01  # Allow for floating point precision
    end

    # Approve transaction (makes it immutable)
    def approve!
      unless balanced?
        raise StandardError, "Transaction must be balanced before approval"
      end
      update(status: :approved, approved_at: Time.current)
    end

    # Reject transaction
    def reject!(reason = nil)
      update(status: :rejected, rejection_reason: reason, rejected_at: Time.current)
    end

    # Can only modify draft transactions
    def can_modify?
      draft? || pending?
    end

    # Post transaction for approval
    def post!
      unless balanced?
        raise StandardError, "Transaction must be balanced"
      end
      update(status: :pending, posted_at: Time.current)
    end

    # Create entries using simplified syntax
    def add_entry(account:, debit_amount: 0, credit_amount: 0)
      entries.build(
        account: account,
        debit_amount: debit_amount > 0 ? debit_amount : 0,
        credit_amount: credit_amount > 0 ? credit_amount : 0
      )
    end

    private

    def set_defaults
      self.date ||= Date.today
      self.status ||= 'draft'
    end

    def check_not_approved
      if approved?
        errors.add(:base, "Cannot delete approved transactions")
        throw :abort
      end
    end
  end
end
