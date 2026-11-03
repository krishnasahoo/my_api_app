# ==================== Base API Controller ====================
# Provides common functionality for all API controllers:
# - JWT authentication
# - Tenant scoping
# - Error handling
# - Rate limiting

require 'pagy/backend'

module Api
  class BaseController < ActionController::API
    include ActionController::MimeResponds
    include Pagy::Backend

    before_action :set_request_context
    before_action :authenticate_request!
    before_action :set_current_tenant
    before_action :check_rate_limit

    rescue_from StandardError, with: :handle_error
    rescue_from ActiveRecord::RecordNotFound, with: :handle_not_found
    rescue_from ActiveRecord::RecordInvalid, with: :handle_validation_error

    attr_reader :current_user, :current_tenant

    protected

    # Set request context for logging and request tracking
    def set_request_context
      RequestStore.store[:request_id] = request.headers['X-Request-ID'] || SecureRandom.uuid
      RequestStore.store[:api_version] = params[:version] || 'v1'
    end

    # JWT authentication
    def authenticate_request!
      token = extract_token_from_headers
      return unauthorized("Missing authentication token") unless token.present?

      @current_user = AuthenticatorService.validate_token(token)
      return unauthorized("Invalid or expired token") unless @current_user.present?
    end

    # Set current tenant from authenticated user
    def set_current_tenant
      @current_tenant = current_user.tenant
      CurrentTenant.set(@current_tenant)
    end

    # Check rate limiting
    def check_rate_limit
      limit_key = rate_limit_key
      result = RateLimiter.check_limit(limit_key, rate_limit_config)

      response.set_header('X-RateLimit-Limit', result[:limit].to_s)
      response.set_header('X-RateLimit-Remaining', result[:remaining].to_s)
      response.set_header('X-RateLimit-Reset', result[:reset_at].to_i.to_s)

      return if result[:allowed]

      rate_limited(result)
    end

    # Rate limit key based on user/tenant
    def rate_limit_key
      "#{current_user.id}:#{current_tenant.id}"
    end

    # Rate limit config based on user role
    def rate_limit_config
      case current_user.role
      when 'admin'
        RateLimiter::DEFAULT_LIMITS[:admin]
      when 'member'
        RateLimiter::DEFAULT_LIMITS[:authenticated]
      else
        RateLimiter::DEFAULT_LIMITS[:default]
      end
    end

    # Extract JWT from Authorization header
    def extract_token_from_headers
      authorization = request.headers['Authorization']
      return nil unless authorization.present?

      match = authorization.match(/Bearer\s+(.*)$/)
      match[1] if match.present?
    end

    # ==================== Response Helpers ====================

    def success(data = nil, status: 200, message: nil)
      response_body = { success: true }
      response_body[:message] = message if message.present?
      response_body[:data] = data if data.present?

      render json: response_body, status: status
    end

    def paginated(collection, serializer:, status: 200)
      page = params[:page] || 1
      per_page = [params[:per_page].to_i, 100].min
      per_page = 20 if per_page.zero?

      pagy, items = pagy(collection, page: page, items_per_page: per_page)

      render json: {
        success: true,
        data: ActiveModelSerializers::SerializableResource.new(
          items,
          each_serializer: serializer
        ),
        pagination: {
          current_page: page,
          per_page: per_page,
          total_count: pagy.count,
          total_pages: pagy.pages
        }
      }, status: status
    end

    # ==================== Error Handlers ====================

    def unauthorized(message = "Unauthorized")
      render json: { success: false, error: message }, status: :unauthorized
    end

    def forbidden(message = "Forbidden")
      render json: { success: false, error: message }, status: :forbidden
    end

    def not_found(message = "Resource not found")
      render json: { success: false, error: message }, status: :not_found
    end

    def rate_limited(limit_result)
      render json: {
        success: false,
        error: "Rate limit exceeded",
        retry_after: (limit_result[:reset_at].to_i - Time.current.to_i)
      }, status: :too_many_requests
    end

    def handle_error(error)
      Rails.logger.error("API Error: #{error.class} - #{error.message}\n#{error.backtrace&.join("\n")}")
      
      render json: {
        success: false,
        error: error.message
      }, status: :internal_server_error
    end

    def handle_not_found(error)
      render json: {
        success: false,
        error: "Resource not found"
      }, status: :not_found
    end

    def handle_validation_error(error)
      render json: {
        success: false,
        error: "Validation failed",
        errors: error.record.errors.full_messages
      }, status: :unprocessable_entity
    end
  end
end
