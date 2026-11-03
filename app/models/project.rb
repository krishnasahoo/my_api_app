# ==================== Project Model ====================
# Projects are scoped to tenants and contain events
# Used to organize events and data within a tenant

class Project < ApplicationRecord
  tenant_scoped!

  belongs_to :tenant
  has_many :events, dependent: :destroy

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: { scope: :tenant_id }
  validates :description, length: { maximum: 1000 }
  validates :status, inclusion: { in: %w[active archived] }

  enum :status, { active: 'active', archived: 'archived' }

  scope :active, -> { where(status: :active) }

  before_create :set_defaults

  # Generate API key for project
  def generate_api_key
    update(api_key: SecureRandom.hex(32))
  end

  private

  def set_defaults
    self.status ||= 'active'
  end
end
