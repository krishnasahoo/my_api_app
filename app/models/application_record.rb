class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  # ==================== Multi-Tenancy Support ====================
  # Automatically scope queries to current tenant
  # Enforce tenant isolation at the model level

  # Define which tenant_id to use for all queries
  # This is set via CurrentTenant context
  class_attribute :tenant_scoped, default: false

  before_create :set_tenant_id, if: :tenant_scoped?
  
  default_scope -> { with_current_tenant } if tenant_scoped

  class << self
    # Set current tenant context for database operations
    def with_tenant(tenant)
      CurrentTenant.set(tenant)
      yield
    ensure
      CurrentTenant.clear
    end

    # Scope queries to current tenant
    def with_current_tenant
      tenant = CurrentTenant.get
      return all unless tenant.present?
      where(tenant_id: tenant.id)
    end

    # Explicitly set a model to be tenant-scoped
    def tenant_scoped!
      self.tenant_scoped = true
    end
  end

  private

  def set_tenant_id
    self.tenant_id = CurrentTenant.get&.id if tenant_scoped?
  end

  def tenant_scoped?
    self.class.tenant_scoped && CurrentTenant.get.present?
  end
end
