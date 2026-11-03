# ==================== Process Events Job ====================
# Sidekiq job for asynchronously processing ingested events
# Handles batching, validation, analytics aggregation, and error handling

class ProcessEventsJob
  include Sidekiq::Job

  sidekiq_options retry: 5, dead: true

  def perform(tenant_id:, project_id: nil, event_ids:)
    @tenant = Tenant.find(tenant_id)
    @project_id = project_id

    Rails.logger.info({
      message: "Processing events",
      tenant_id: tenant_id,
      project_id: project_id,
      event_count: event_ids.size,
      job_id: jid
    })

    CurrentTenant.with(@tenant) do
      events = Event.where(id: event_ids, status: :pending)
      
      events.find_each do |event|
        process_event(event)
      end
    end
  rescue StandardError => e
    Rails.logger.error({
      message: "Event processing failed",
      error: e.message,
      backtrace: e.backtrace.first(5),
      job_id: jid
    })
    raise e
  end

  private

  def process_event(event)
    case event.event_type
    when 'user.created'
      handle_user_created(event)
    when 'user.updated'
      handle_user_updated(event)
    when 'transaction.created'
      handle_transaction_created(event)
    when 'transaction.completed'
      handle_transaction_completed(event)
    when /custom\..+/
      handle_custom_event(event)
    else
      handle_unknown_event(event)
    end

    # Publish event to Redis for real-time subscribers
    publish_to_redis(event)
    
    event.mark_processed!
  rescue StandardError => e
    event.mark_failed!(e)
    raise e
  end

  # Handle user.created events
  def handle_user_created(event)
    payload = event.payload || {}
    
    # Store analytics about user creation
    AnalyticsEvent.create(
      tenant_id: @tenant.id,
      event_type: 'user.created',
      user_id: payload['user_id'],
      metadata: payload,
      recorded_at: event.created_at
    )
  end

  # Handle user.updated events
  def handle_user_updated(event)
    # Track user updates
    AnalyticsEvent.create(
      tenant_id: @tenant.id,
      event_type: 'user.updated',
      user_id: event.payload['user_id'],
      metadata: event.payload,
      recorded_at: event.created_at
    )
  end

  # Handle custom events
  def handle_custom_event(event)
    # Store analytics about custom events
    AnalyticsEvent.create(
      tenant_id: @tenant.id,
      event_type: event.event_type,
      metadata: event.payload,
      recorded_at: event.created_at
    )
  end

  def handle_transaction_created(event)
    # Could create ledger transactions automatically
    AnalyticsEvent.create(
      tenant_id: @tenant.id,
      event_type: 'transaction.created',
      metadata: event.payload,
      recorded_at: event.created_at
    )
  end

  def handle_transaction_completed(event)
    AnalyticsEvent.create(
      tenant_id: @tenant.id,
      event_type: 'transaction.completed',
      metadata: event.payload,
      recorded_at: event.created_at
    )
  end

  def handle_unknown_event(event)
    Rails.logger.warn({
      message: "Unknown event type processed",
      event_type: event.event_type,
      event_id: event.event_id
    })

    # Still store it for analysis
    AnalyticsEvent.create(
      tenant_id: @tenant.id,
      event_type: "unknown:#{event.event_type}",
      metadata: event.payload,
      recorded_at: event.created_at
    )
  end

  def publish_to_redis(event)
    redis = Redis.new(url: ENV.fetch("REDIS_URL", "redis://localhost:6379/1"))
    
    payload = {
      event_id: event.event_id,
      type: event.event_type,
      status: event.status,
      data: event.payload
    }
    
    redis.publish("events:#{@tenant.id}", payload.to_json)
  end
end
