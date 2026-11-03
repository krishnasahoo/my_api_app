source "https://rubygems.org"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 7.2.3", ">= 7.2.3.1"
# Use postgresql as the database for Active Record
gem "pg", "~> 1.1"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"

# ==================== API & Authentication ====================
# JWT token authentication
gem "jwt", "~> 2.8"
# Secure password hashing
gem "bcrypt", "~> 3.1.7"
# Rack CORS for handling Cross-Origin Resource Sharing
gem "rack-cors", "~> 2.0"
# JSON API serializers
gem "active_model_serializers", "~> 0.10.13"

# ==================== Background Jobs & Caching ====================
# Redis for caching, background jobs, and pub/sub
gem "redis", ">= 4.0.1"
# Background job processing
gem "sidekiq", "~> 7.3"
# Reliable job scheduling
gem "sidekiq-scheduler", "~> 5.0"
# Rack Sidekiq web UI
# gem "sidekiq-web" # included with sidekiq

# ==================== Observability & Logging ====================
# Structured logging
gem "semantic_logger", "~> 4.13"
# Request ID and correlation tracking
gem "request_store", "~> 1.5"

# ==================== API Documentation ====================
# OpenAPI/Swagger documentation
gem "rswag-api", "~> 2.13"
gem "rswag-ui", "~> 2.13"

# ==================== Utilities ====================
# Environment variables
gem "dotenv-rails", "~> 2.8"
# JSON schema validation
gem "json_schema", "~> 0.20"
# Pagination
gem "pagy", "~> 8.4"
# Query object pattern utility
gem "active_interaction", "~> 5.3"

# ==================== Development & Testing ====================
group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri mswin mswin64 mingw x64_mingw ], require: "debug/prelude"

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  # Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
  gem "rubocop-rails-omakase", require: false

  # Testing framework
  gem "rspec-rails", "~> 7.0"
  # Factory fixtures
  gem "factory_bot_rails", "~> 6.4"
  # Fixtures for testing
  gem "faker", "~> 3.5"
  # Request specs
  gem "rspec-json_expectations", "~> 2.2"
end

group :development do
  # API documentation generation
  gem "rswag-specs", "~> 2.13"
end

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ mswin mswin64 mingw x64_mingw jruby ]

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false


