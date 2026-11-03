module Api
  module V1
    class EventsController < BaseController
      # POST /api/v1/events/batch
      # Accept and ingest batch events asynchronously
      def batch_ingest
        events_data = params.require(:events)
        project_id = params[:project_id]

        return render json: {
          success: false,
          error: "Events must be an array"
        }, status: :bad_request unless events_data.is_a?(Array)

        return render json: {
          success: false,
          error: "Events array cannot be empty"
        }, status: :bad_request if events_data.empty?

        return render json: {
          success: false,
          error: "Too many events in batch (max 1000)"
        }, status: :bad_request if events_data.size > 1000

        # Create events in the database
        events = Event.create_batch(
          tenant_id: current_tenant.id,
          events: events_data.map { |e| e.is_a?(Hash) ? e : e.to_h }
        )

        # Queue background job to process events
        ProcessEventsJob.perform_later(
          tenant_id: current_tenant.id,
          project_id: project_id,
          event_ids: events.map(&:id)
        )

        render json: {
          success: true,
          message: "Events queued for processing",
          data: {
            count: events.size,
            event_ids: events.map(&:event_id)
          }
        }, status: :accepted
      end

      # GET /api/v1/events
      def index
        events = current_tenant.events.order(created_at: :desc)
        events = events.by_type(params[:type]) if params[:type].present?
        events = events.by_status(params[:status]) if params[:status].present?

        paginated(events, serializer: EventSerializer)
      end

      # GET /api/v1/events/:id
      def show
        event = current_tenant.events.find(params[:id])
        render json: event, serializer: EventSerializer, status: :ok
      end

      # GET /api/v1/events/stream (Server-Sent Events)
      def stream
        response.headers['Content-Type'] = 'text/event-stream'
        response.headers['Cache-Control'] = 'no-cache'
        response.headers['Connection'] = 'keep-alive'

        sse = SSE.new(response.stream)
        
        # Subscribe to Redis for new events
        redis = Redis.new(url: ENV.fetch("REDIS_URL", "redis://localhost:6379/1"))
        redis.subscribe("events:#{current_tenant.id}") do |on|
          on.message do |_channel, message|
            event_data = JSON.parse(message)
            sse.write(event_data, event: 'event')
          end
        end
      rescue IOError
        # Client disconnected
      ensure
        sse.close if sse
      end
    end
  end
end
