module Api
  module V1
    class UsersController < BaseController
      before_action :set_user, only: [:show, :update, :change_password, :update_role]

      # GET /api/v1/users
      def index
        users = current_tenant.users.includes(:api_tokens)
        paginated(users, serializer: UserSerializer)
      end

      # GET /api/v1/users/:id
      def show
        render json: @user, serializer: UserSerializer, status: :ok
      end

      # PATCH /api/v1/users/:id
      def update
        if @user.update(user_params)
          render json: @user, serializer: UserSerializer, status: :ok
        else
          render json: {
            success: false,
            errors: @user.errors.full_messages
          }, status: :unprocessable_entity
        end
      end

      # PATCH /api/v1/users/:id/change_password
      def change_password
        unless @user.authenticate(params[:current_password])
          return render json: {
            success: false,
            error: "Current password is incorrect"
          }, status: :unauthorized
        end

        if @user.update(password: params[:new_password])
          render json: {
            success: true,
            message: "Password changed successfully"
          }, status: :ok
        else
          render json: {
            success: false,
            errors: @user.errors.full_messages
          }, status: :unprocessable_entity
        end
      end

      # PATCH /api/v1/users/:id/update_role
      def update_role
        # Only admins can update roles
        return forbidden("Only admins can update user roles") unless current_user.admin?

        if @user.update(role: params[:role])
          render json: @user, serializer: UserSerializer, status: :ok
        else
          render json: {
            success: false,
            errors: @user.errors.full_messages
          }, status: :unprocessable_entity
        end
      end

      private

      def set_user
        @user = current_tenant.users.find(params[:id])
        return forbidden unless @user == current_user || current_user.admin?
      end

      def user_params
        params.require(:user).permit(:first_name, :last_name)
      end
    end
  end
end
