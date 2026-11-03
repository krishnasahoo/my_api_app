# ==================== JWT Configuration ====================
# Configuration for JSON Web Tokens used in authentication
# Tokens are signed with a secret key and have an expiration time

module JwtConfig
  # Secret key for signing tokens - in production, use environment variable
  SECRET_KEY = ENV.fetch("JWT_SECRET", "dev-secret-key-change-in-production")

  # Token expiration in seconds (24 hours)
  EXPIRATION_TIME = 24 * 60 * 60

  # Algorithm for token signing
  ALGORITHM = "HS256"

  # Allowed clock skew for token validation (in seconds)
  LEEWAY = 10

  class << self
    # Encode a JWT token
    def encode(payload, expires_in = EXPIRATION_TIME)
      payload = payload.dup
      payload[:exp] = Time.current.to_i + expires_in
      payload[:iat] = Time.current.to_i

      JWT.encode(payload, SECRET_KEY, ALGORITHM)
    end

    # Decode and verify a JWT token
    def decode(token)
      JWT.decode(token, SECRET_KEY, true, {
        algorithm: ALGORITHM,
        leeway: LEEWAY
      }).first
    rescue JWT::DecodeError, JWT::ExpiredSignature, JWT::InvalidSignature => e
      Rails.logger.warn("JWT decode error: #{e.message}")
      nil
    end
  end
end

# Make JwtConfig available globally
Object.const_set(:JwtConfig, JwtConfig) unless Object.const_defined?(:JwtConfig)
