class EventSerializer < ActiveModel::Serializer
  attributes :id, :event_id, :event_type, :status, :payload, :metadata, :created_at, :processed_at, :error_message
end
