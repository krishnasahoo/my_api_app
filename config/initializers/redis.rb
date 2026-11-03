# ==================== Redis Connection Pooling ====================
# Configure Redis connection for caching, background jobs, and pub/sub
# This initializer sets up connection pooling for optimal performance

require 'redis'

# Read Redis URL from environment or use default development URL
REDIS_URL = ENV.fetch("REDIS_URL", "redis://localhost:6379/1")

# Create Redis connection pool
Redis.new(url: REDIS_URL, timeout: 5, reconnect_attempts: 3)

# Set default cache store to Redis
Rails.application.config.cache_store = :redis_cache_store, {
  url: REDIS_URL,
  error_handler: ->(method:, returning:, exception:) {
    Rails.logger.error("Redis #{method} error: #{exception.message}")
  }
}

# Configure Sidekiq to use the same Redis connection
Sidekiq.configure_server do |config|
  config.redis = { url: REDIS_URL, size: 10 }
  config.server_middleware do |chain|
    # Add custom middleware for Sidekiq jobs
  end
end

Sidekiq.configure_client do |config|
  config.redis = { url: REDIS_URL, size: 5 }
end
