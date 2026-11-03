module Api
  module V1
    module Analytics
      class EventsController < BaseController
        # GET /api/v1/analytics/events/summary
        def summary
          summary_data = {
            total_events: current_tenant.events.count,
            pending: current_tenant.events.pending.count,
            processed: current_tenant.events.processed.count,
            failed: current_tenant.events.failed.count,
            by_type: current_tenant.events.group(:event_type).count
          }

          render json: {
            success: true,
            data: summary_data
          }, status: :ok
        end

        # GET /api/v1/analytics/events/hourly
        def hourly_breakdown
          hours = params[:hours].to_i.nonzero? || 24
          
          breakdown = AnalyticsEvent.between_dates(
            hours.hours.ago,
            Time.current
          ).group_by { |e| e.recorded_at&.beginning_of_hour }
            .map { |time, events| { time: time&.iso8601, count: events.size } }
            .sort_by { |h| h[:time] }

          render json: {
            success: true,
            data: {
              period: "hourly",
              hours: hours,
              breakdown: breakdown
            }
          }, status: :ok
        end
      end
    end
  end
end
