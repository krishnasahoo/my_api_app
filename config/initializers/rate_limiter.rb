# ==================== Rate Limiting Configuration ====================
# Token bucket algorithm implementation using Redis for distributed rate limiting
# Allows configurable limits per tenant/user with fast in-memory checks

module RateLimiter
  # Default rate limits (requests per time window)
  DEFAULT_LIMITS = {
    default: { requests: 1000, window: 3600 },  # 1000 req/hour for public
    authenticated: { requests: 5000, window: 3600 },  # 5000 req/hour for authenticated
    admin: { requests: 10000, window: 3600 }  # 10000 req/hour for admin
  }.freeze

  class << self
    # Check if a request is allowed under rate limit
    # Returns: [allowed: boolean, remaining: integer, reset_at: Time]
    def check_limit(key, limit_config = DEFAULT_LIMITS[:default])
      redis = Redis.new(url: ENV.fetch("REDIS_URL", "redis://localhost:6379/1"))
      
      now = Time.current.to_i
      window_start = now - limit_config[:window]
      
      # Use ZSET to store request timestamps
      key_name = "rate_limit:#{key}"
      
      # Remove old requests outside the window
      redis.zremrangebyscore(key_name, "-inf", window_start)
      
      # Count requests in current window
      request_count = redis.zcard(key_name)
      
      allowed = request_count < limit_config[:requests]
      
      if allowed
        # Add current request timestamp
        redis.zadd(key_name, now, "#{now}-#{rand(10000)}")
        redis.expire(key_name, limit_config[:window] + 10)
      end
      
      reset_at = Time.at(window_start + limit_config[:window])
      
      {
        allowed: allowed,
        remaining: [limit_config[:requests] - request_count - 1, 0].max,
        limit: limit_config[:requests],
        reset_at: reset_at
      }
    end

    # Reset rate limit for a specific key
    def reset(key)
      redis = Redis.new(url: ENV.fetch("REDIS_URL", "redis://localhost:6379/1"))
      redis.del("rate_limit:#{key}")
    end
  end
end

Object.const_set(:RateLimiter, RateLimiter) unless Object.const_defined?(:RateLimiter)
