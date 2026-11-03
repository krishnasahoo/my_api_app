# ==================== Semantic Logger Configuration ====================
# Structured logging with correlation IDs for request tracking and debugging
# All logs are formatted as JSON for easy parsing by log aggregation services

# Add file appender for structured JSON logging
SemanticLogger.add_appender(
  appender: :file,
  file_name: Rails.root.join("log/#{Rails.env}.log").to_s,
  formatter: :json
)

# Set log level based on environment
SemanticLogger.default_level = Rails.env.production? ? :info : :debug

# Do not override Rails.logger here because Rails expects a logger
# that supports broadcast_to for server log output.
# Keep SemanticLogger appenders configured for structured file logging.
