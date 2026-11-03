module Api
  module V1
    class TenantsController < BaseController
      before_action :set_tenant, only: [:show, :update]

      # GET /api/v1/tenants/:id
      def show
        render json: @tenant, serializer: TenantSerializer, status: :ok
      end

      # PATCH /api/v1/tenants/:id
      def update
        return forbidden unless current_user.admin?

        if @tenant.update(tenant_params)
          render json: @tenant, serializer: TenantSerializer, status: :ok
        else
          render json: {
            success: false,
            errors: @tenant.errors.full_messages
          }, status: :unprocessable_entity
        end
      end

      private

      def set_tenant
        @tenant = Tenant.find(params[:id])
        return forbidden unless @tenant == current_tenant
      end

      def tenant_params
        params.require(:tenant).permit(:name, metadata: {})
      end
    end
  end
end
