# ==================== Account Model ====================
# Represents a ledger account (asset, liability, equity, revenue, expense)
# All accounts belong to a tenant and are immutable once created

class Account < ApplicationRecord
  tenant_scoped!

  belongs_to :tenant
  has_many :entries, dependent: :destroy

  validates :number, presence: true, uniqueness: { scope: :tenant_id }
  validates :name, presence: true
  validates :account_type, presence: true, inclusion: { 
    in: %w[asset liability equity revenue expense]
  }
  validates :status, inclusion: { in: %w[active inactive] }

  enum :account_type, {
    asset: 'asset',
    liability: 'liability',
    equity: 'equity',
    revenue: 'revenue',
    expense: 'expense'
  }

  enum :status, { active: 'active', inactive: 'inactive' }

  scope :active, -> { where(status: :active) }
  scope :by_type, ->(type) { where(account_type: type) }

  # Calculate account balance using debits and credits
  # Account balance depends on account type:
  # Assets increase with debits, decrease with credits
  # Liabilities increase with credits, decrease with debits
  # Equity increases with credits, decreases with debits
  # Revenue increases with credits, decreases with debits
  # Expenses increase with debits, decrease with credits
  def balance
    debits = entries.sum(:debit_amount)
    credits = entries.sum(:credit_amount)

    case account_type
    when 'asset', 'expense'
      debits - credits
    when 'liability', 'equity', 'revenue'
      credits - debits
    else
      0
    end
  end

  # Get balance at a specific point in time
  def balance_at(timestamp)
    debits = entries.where("created_at <= ?", timestamp).sum(:debit_amount)
    credits = entries.where("created_at <= ?", timestamp).sum(:credit_amount)

    case account_type
    when 'asset', 'expense'
      debits - credits
    when 'liability', 'equity', 'revenue'
      credits - debits
    else
      0
    end
  end

  # Get all transaction entries for this account
  def transaction_entries
    entries.order(created_at: :desc)
  end
end
