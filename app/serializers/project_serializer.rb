class ProjectSerializer < ActiveModel::Serializer
  attributes :id, :name, :slug, :description, :status, :created_at
end
