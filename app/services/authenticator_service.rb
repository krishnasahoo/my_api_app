# ==================== JWT Authenticator Service ====================
# Handles user authentication and JWT token generation
# Validates credentials and generates/refreshes JWT tokens

class AuthenticatorService
  class InvalidCredentials < StandardError; end

  def initialize(email:, password:, tenant_id: nil)
    @email = email
    @password = password
    @tenant_id = tenant_id
  end

  # Authenticate user and return JWT token
  def authenticate
    user = find_user
    raise InvalidCredentials, "Invalid email or password" unless user&.authenticate(@password)
    
    user.update(last_login_at: Time.current)
    { user: user, token: self.class.generate_token(user) }
  end

  # Register a new user
  def self.register(email:, password:, first_name:, last_name:, tenant_id: nil, role: 'member')
    tenant = find_or_create_tenant(tenant_id)
    
    user = tenant.users.build(
      email: email,
      password: password,
      first_name: first_name,
      last_name: last_name,
      role: role,
      status: 'active'
    )

    raise StandardError, "Failed to create user: #{user.errors.full_messages.join(', ')}" unless user.save

    { user: user, token: generate_token(user) }
  end

  # Refresh JWT token
  def self.refresh_token(token)
    decoded = JwtConfig.decode(token)
    raise InvalidCredentials, "Invalid token" unless decoded

    user = User.find_by(id: decoded['user_id'])
    raise InvalidCredentials, "User not found" unless user

    { user: user, token: generate_token(user) }
  end

  # Validate and decode JWT token
  def self.validate_token(token)
    decoded = JwtConfig.decode(token)
    return nil unless decoded

    user = User.find_by(id: decoded['user_id'])
    return nil unless user && user.active?

    user
  end

  private

  def find_user
    if @tenant_id
      Tenant.find_by(id: @tenant_id)&.users&.find_by(email: @email)
    else
      # For multi-tenant, email is scoped to tenant, so we need to handle this differently
      # In a real system, you'd either:
      # 1. Require tenant_id during login
      # 2. Use a primary users table not scoped to tenant
      # For now, we'll require tenant_id
      raise InvalidCredentials, "Tenant must be specified"
    end
  end

  def self.generate_token(user)
    payload = {
      user_id: user.id,
      tenant_id: user.tenant_id,
      email: user.email,
      role: user.role
    }
    JwtConfig.encode(payload)
  end

  def self.find_or_create_tenant(tenant_id)
    return Tenant.find(tenant_id) if tenant_id.present?

    # Create a default tenant for the user with unique name
    tenant_name = "Default Tenant #{SecureRandom.hex(4)}"
    slug = "default-#{SecureRandom.hex(4)}"

    # Ensure uniqueness
    while Tenant.exists?(name: tenant_name) || Tenant.exists?(slug: slug)
      tenant_name = "Default Tenant #{SecureRandom.hex(4)}"
      slug = "default-#{SecureRandom.hex(4)}"
    end

    Tenant.create!(
      name: tenant_name,
      slug: slug
    )
  end
end
