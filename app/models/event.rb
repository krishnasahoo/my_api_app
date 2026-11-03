# ==================== Event Model ====================
# Represents an event ingested into the system
# Events are processed asynchronously by Sidekiq workers
# Stored with full payload for replay and analytics

class Event < ApplicationRecord
  tenant_scoped!

  belongs_to :tenant
  belongs_to :project, optional: true

  validates :event_type, presence: true
  validates :payload, presence: true
  validates :status, inclusion: { in: %w[pending processed failed] }

  enum :status, {
    pending: 'pending',
    processed: 'processed',
    failed: 'failed'
  }

  # JSONB columns for flexible event data
  store_accessor :payload
  store_accessor :metadata

  before_create :set_defaults
  before_create :set_event_id

  scope :by_type, ->(type) { where(event_type: type) }
  scope :pending, -> { where(status: :pending) }
  scope :failed, -> { where(status: :failed) }
  scope :processed, -> { where(status: :processed) }
  scope :recent, -> { order(created_at: :desc) }

  def self.create_batch(tenant_id:, events:)
    records = events.map do |event|
      new(
        tenant_id: tenant_id,
        event_type: event['type'],
        payload: event['data'] || {},
        metadata: event['metadata'] || {},
        external_id: event['id']
      )
    end
    import(records)
    records
  end

  # Mark as processed
  def mark_processed!(result = nil)
    update(
      status: :processed,
      processed_at: Time.current,
      processing_result: result
    )
  end

  # Mark as failed with error
  def mark_failed!(error)
    update(
      status: :failed,
      failed_at: Time.current,
      error_message: error.is_a?(Exception) ? error.message : error.to_s,
      error_backtrace: error.is_a?(Exception) ? error.backtrace&.join("\n") : nil,
      retry_count: (retry_count || 0) + 1
    )
  end

  # Can this event be retried?
  def retryable?
    failed? && (retry_count || 0) < 3
  end

  # Reset for retry
  def reset_for_retry!
    update(
      status: :pending,
      failed_at: nil,
      error_message: nil,
      error_backtrace: nil
    )
  end

  private

  def set_defaults
    self.status ||= 'pending'
    self.retry_count ||= 0
  end

  def set_event_id
    self.event_id = SecureRandom.uuid unless event_id.present?
  end
end
