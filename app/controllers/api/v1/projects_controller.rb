module Api
 module V1
    class ProjectsController < BaseController
      before_action :get_tenant
      before_action :set_project, only: [:show, :update, :destroy]

      # GET /api/v1/tenants/:tenant_id/projects
      def index
        projects = @tenant.projects.order(created_at: :desc)
        paginated(projects, serializer: ProjectSerializer)
      end

      # POST /api/v1/tenants/:tenant_id/projects
      def create
        return forbidden unless current_user.admin?

        @project = @tenant.projects.build(project_params)

        if @project.save
          render json: @project, serializer: ProjectSerializer, status: :created
        else
          render json: {
            success: false,
            errors: @project.errors.full_messages
          }, status: :unprocessable_entity
        end
      end

      # GET /api/v1/tenants/:tenant_id/projects/:id
      def show
        render json: @project, serializer: ProjectSerializer, status: :ok
      end

      # PATCH /api/v1/tenants/:tenant_id/projects/:id
      def update
        return forbidden unless current_user.admin?

        if @project.update(project_params)
          render json: @project, serializer: ProjectSerializer, status: :ok
        else
          render json: {
            success: false,
            errors: @project.errors.full_messages
          }, status: :unprocessable_entity
        end
      end

      # DELETE /api/v1/tenants/:tenant_id/projects/:id
      def destroy
        return forbidden unless current_user.admin?

        @project.destroy
        render json: { success: true, message: "Project deleted" }, status: :ok
      end

      private

      def get_tenant
        @tenant = current_tenant
        return not_found unless @tenant
      end

      def set_project
        @project = @tenant.projects.find(params[:id])
      end

      def project_params
        params.require(:project).permit(:name, :slug, :description, :status)
      end
    end
  end
end
