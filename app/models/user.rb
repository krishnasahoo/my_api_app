# ==================== User Model ====================
# Represents a user in a tenant with role-based access control
# Users are scoped to tenants and have specific roles (admin, member, viewer)

class User < ApplicationRecord
  tenant_scoped!

  belongs_to :tenant
  has_many :api_tokens, dependent: :destroy

  validates :email, presence: true, uniqueness: { scope: :tenant_id }, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :first_name, :last_name, presence: true
  validates :password_digest, presence: true, unless: :skip_password_validation
  validates :role, presence: true, inclusion: { in: %w[admin member viewer] }
  validates :status, presence: true, inclusion: { in: %w[active inactive invited] }

  has_secure_password validations: false

  enum :role, { admin: 'admin', member: 'member', viewer: 'viewer' }
  enum :status, { active: 'active', inactive: 'inactive', invited: 'invited' }

  attr_accessor :skip_password_validation

  scope :active, -> { where(status: :active) }
  scope :admins, -> { where(role: :admin) }

  before_create :set_defaults

  # Check if user has a specific role or higher
  def has_role?(role)
    role_priority = { 'viewer' => 1, 'member' => 2, 'admin' => 3 }
    role_priority[self.role].to_i >= role_priority[role].to_i
  end

  # Create API token for user
  def create_api_token(name:, expires_in: nil)
    api_tokens.create(
      name: name,
      token: SecureRandom.hex(32),
      expires_at: expires_in ? Time.current + expires_in : nil
    )
  end

  # Full name
  def full_name
    "#{first_name} #{last_name}"
  end

  private

  def set_defaults
    self.status ||= 'active'
    self.role ||= 'member'
  end
end
