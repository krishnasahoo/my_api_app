module Api
  module V1
    # ==================== Auth Controller ====================
    # Handles user registration, login, token refresh, and logout
    # No authentication required for register and login

    class AuthController < ActionController::API
      include ActionController::MimeResponds

      before_action :set_request_context, only: [:register, :login]
      before_action :authenticate_request!, only: [:refresh, :logout]

      rescue_from AuthenticatorService::InvalidCredentials, with: :handle_invalid_credentials

      # POST /api/v1/auth/register
      def register
        result = AuthenticatorService.register(
          email: params[:email],
          password: params[:password],
          first_name: params[:first_name],
          last_name: params[:last_name],
          role: params[:role] || 'member'
        )

        render json: {
          success: true,
          message: "User registered successfully",
          data: {
            user: serialize_user(result[:user]),
            tenant: serialize_tenant(result[:user].tenant),
            token: result[:token]
          }
        }, status: :created
      end

      # POST /api/v1/auth/login
      def login
        tenant_id = params[:tenant_id]
        authenticator = AuthenticatorService.new(
          email: params[:email],
          password: params[:password],
          tenant_id: tenant_id
        )

        result = authenticator.authenticate

        render json: {
          success: true,
          message: "Login successful",
          data: {
            user: serialize_user(result[:user]),
            tenant: serialize_tenant(result[:user].tenant),
            token: result[:token]
          }
        }, status: :ok
      end

      # POST /api/v1/auth/refresh
      def refresh
        begin
          token = extract_token_from_headers
          result = AuthenticatorService.refresh_token(token)

          render json: {
            success: true,
            message: "Token refreshed successfully",
            data: {
              user: serialize_user(result[:user]),
              token: result[:token]
            }
          }, status: :ok
        rescue AuthenticatorService::InvalidCredentials => e
          render json: {
            success: false,
            error: e.message
          }, status: :unauthorized
        end
      end

      # POST /api/v1/auth/logout
      def logout
        # In a stateless JWT system, logout is mainly a client-side action
        # But we can optionally invalidate tokens by adding them to a blacklist
        # For now, we'll just return success
        render json: {
          success: true,
          message: "Logout successful"
        }, status: :ok
      end

      private

      def serialize_user(user)
        {
          id: user.id,
          email: user.email,
          first_name: user.first_name,
          last_name: user.last_name,
          full_name: user.full_name,
          role: user.role,
          status: user.status,
          tenant_id: user.tenant_id,
          created_at: user.created_at
        }
      end

      def serialize_tenant(tenant)
        {
          id: tenant.id,
          name: tenant.name,
          slug: tenant.slug,
          status: tenant.status
        }
      end

      def set_request_context
        RequestStore.store[:request_id] = request.headers['X-Request-ID'] || SecureRandom.uuid
      end

      def extract_token_from_headers
        authorization = request.headers['Authorization']
        return nil unless authorization.present?

        match = authorization.match(/Bearer\s+(.*)$/)
        match[1] if match.present?
      end

      def handle_invalid_credentials(error)
        render json: {
          success: false,
          error: error.message
        }, status: :unauthorized
      end

      def authenticate_request!
        token = extract_token_from_headers
        @current_user = AuthenticatorService.validate_token(token) if token.present?

        return if @current_user.present?

        render json: {
          success: false,
          error: "Invalid or expired token"
        }, status: :unauthorized
      end
    end
  end
end
