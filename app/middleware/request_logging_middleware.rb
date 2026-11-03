# ==================== Request Logging Middleware ====================
# Logs all API requests with structured JSON format
# Tracks request ID for correlation across services

class RequestLoggingMiddleware
  def initialize(app)
    @app = app
  end

  def call(env)
    request_id = env['HTTP_X_REQUEST_ID'] || SecureRandom.uuid
    RequestStore.store[:request_id] = request_id

    request = Rack::Request.new(env)
    start_time = Time.current

    status, headers, body = @app.call(env)

    duration = ((Time.current - start_time) * 1000).round(2)

    # Log request details
    log_request(request, status, duration, request_id)

    # Add request ID to response headers
    headers['X-Request-ID'] = request_id

    [status, headers, body]
  ensure
    RequestStore.delete(:request_id)
  end

  private

  def log_request(request, status, duration, request_id)
    Rails.logger.info(
      action: 'http_request',
      request_id: request_id,
      method: request.request_method,
      path: request.path,
      status: status,
      duration_ms: duration,
      user_agent: request.user_agent,
      remote_ip: request.ip,
      timestamp: Time.current.iso8601
    )
  end
end
