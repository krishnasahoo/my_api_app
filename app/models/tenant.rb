# ==================== Tenant Model ====================
# Represents a tenant in the multi-tenant SaaS platform
# Each tenant is isolated at the row level with tenant_id foreign keys

class Tenant < ApplicationRecord
  has_many :users, dependent: :destroy
  has_many :projects, dependent: :destroy
  has_many :events, dependent: :destroy
  has_many :accounts, dependent: :destroy
  has_many :transactions, dependent: :destroy

  validates :name, presence: true, uniqueness: true
  validates :slug, presence: true, uniqueness: true
  validates :status, presence: true, inclusion: { in: %w[active inactive suspended] }

  enum :status, { active: 'active', inactive: 'inactive', suspended: 'suspended' }

  # Tenant metadata (stored as JSONB)
  store_accessor :metadata, :max_users, :max_projects, :plan_tier

  before_create :generate_api_key
  before_create :set_defaults

  scope :active, -> { where(status: :active) }

  # Generate unique API key for tenant
  def generate_api_key
    self.api_key = SecureRandom.hex(32)
  end

  # Reset API key
  def reset_api_key!
    update(api_key: SecureRandom.hex(32))
  end

  # Check if tenant can perform an action based on plan limits
  def within_user_limit?
    max = metadata['max_users']&.to_i || 100
    users.count < max
  end

  def within_project_limit?
    max = metadata['max_projects']&.to_i || 50
    projects.count < max
  end

  private

  def set_defaults
    self.status ||= 'active'
    self.metadata ||= {}
  end
end
