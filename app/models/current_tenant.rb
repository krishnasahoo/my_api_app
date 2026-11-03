# ==================== Current Tenant Context ====================
# Stores the current tenant in RequestStore for the duration of a request
# All tenant-scoped models will automatically use this context

class CurrentTenant
  class << self
    # Set the current tenant
    def set(tenant)
      RequestStore.store[:current_tenant] = tenant
    end

    # Get the current tenant
    def get
      RequestStore.store[:current_tenant]
    end

    # Clear the current tenant
    def clear
      RequestStore.delete(:current_tenant)
    end

    # Check if a tenant is set
    def set?
      RequestStore.store[:current_tenant].present?
    end

    # Helper to run a block with a specific tenant context
    def with(tenant)
      old_tenant = get
      set(tenant)
      begin
        yield
      ensure
        old_tenant.present? ? set(old_tenant) : clear
      end
    end
  end
end
