# ==================== Analytics Event Model ====================
# Stores processed event analytics for reporting and trend analysis
# Immutable records created from raw events

class AnalyticsEvent < ApplicationRecord
  tenant_scoped!

  belongs_to :tenant

  validates :event_type, presence: true
  validates :tenant_id, presence: true

  enum event_type: {
    'user.created' => 'user.created',
    'user.updated' => 'user.updated',
    'transaction.created' => 'transaction.created',
    'transaction.completed' => 'transaction.completed'
  }

  # JSONB column for flexible metadata
  store_accessor :metadata

  # Prevent updates - these are immutable
  before_update :prevent_update
  before_destroy :prevent_destroy

  scope :by_type, ->(type) { where(event_type: type) }
  scope :recent, -> { order(recorded_at: :desc) }
  scope :between_dates, ->(start_date, end_date) { where(recorded_at: start_date..end_date) }

  # Get hourly breakdown
  def self.hourly_breakdown(event_type = nil, hours = 24)
    query = recent
    query = query.by_type(event_type) if event_type.present?
    query = query.where("recorded_at > ?", hours.hours.ago)

    query.group_by { |e| e.recorded_at&.beginning_of_hour }
      .map { |time, events| { time: time, count: events.size } }
      .sort_by { |h| h[:time] }
  end

  # Get daily breakdown
  def self.daily_breakdown(event_type = nil, days = 7)
    query = recent
    query = query.by_type(event_type) if event_type.present?
    query = query.where("recorded_at > ?", days.days.ago)

    query.group_by { |e| e.recorded_at&.to_date }
      .map { |date, events| { date: date, count: events.size } }
      .sort_by { |h| h[:date] }
  end

  private

  def prevent_update
    if persisted? && changed?
      errors.add(:base, "Analytics events are immutable")
      throw :abort
    end
  end

  def prevent_destroy
    errors.add(:base, "Analytics events cannot be deleted")
    throw :abort
  end
end
