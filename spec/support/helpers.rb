RSpec.configure do |config|
  config.use_transactional_fixtures = true
  config.infer_spec_type_from_file_location!

  # FactoryBot configuration
  config.include FactoryBot::Syntax::Methods

  # Devise helpers for testing
  config.include Devise::Test::ControllerHelpers, type: :controller
  config.include Devise::Test::IntegrationHelpers, type: :request

  # Custom request helpers
  config.include RequestHelpers, type: :request
  config.include AuthenticationHelpers, type: :request
end

module RequestHelpers
  def json
    JSON.parse(response.body)
  end

  def json_response
    JSON.parse(response.body)
  end
end

module AuthenticationHelpers
  def authenticated_headers(user:, tenant: nil)
    tenant ||= user.tenant
    token = JwtConfig.encode(user_id: user.id, tenant_id: tenant.id, email: user.email, role: user.role)
    { 'Authorization' => "Bearer #{token}", 'Content-Type' => 'application/json' }
  end

  def api_request(method, path, headers: {}, **options)
    send(method, path, headers: headers, **options)
  end
end
