# ==================== API Token Model ====================
# API tokens for application-to-application authentication
# Each token can be scoped to specific endpoints and has an expiration

class ApiToken < ApplicationRecord
  belongs_to :user

  validates :token, presence: true, uniqueness: true
  validates :name, presence: true
  validates :user_id, presence: true

  before_create :generate_token

  scope :active, -> { where("expires_at IS NULL OR expires_at > ?", Time.current) }
  scope :expired, -> { where("expires_at IS NOT NULL AND expires_at <= ?", Time.current) }

  # Check if token is still valid
  def valid?
    expires_at.nil? || expires_at > Time.current
  end

  # Revoke the token
  def revoke!
    update(revoked_at: Time.current)
  end

  # Check if token is revoked
  def revoked?
    revoked_at.present?
  end

  private

  def generate_token
    self.token = SecureRandom.hex(32) unless token.present?
  end
end
