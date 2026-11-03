class TenantSerializer < ActiveModel::Serializer
  attributes :id, :name, :slug, :status, :plan_tier, :created_at

  def plan_tier
    object.metadata['plan_tier'] || 'free'
  end
end
