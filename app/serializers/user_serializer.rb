class UserSerializer < ActiveModel::Serializer
  attributes :id, :email, :first_name, :last_name, :full_name, :role, :status, :last_login_at, :created_at

  def full_name
    "#{object.first_name} #{object.last_name}"
  end
end
