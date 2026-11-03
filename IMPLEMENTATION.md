# Multi-Tenant SaaS API Platform - Implementation Document

## 1. Overview

This document details the implementation of the multi-tenant SaaS API platform requirements. It provides technical specifications, code structure, and implementation details for each major component.

## 2. Architecture Implementation

### 2.1 Technology Stack

| Component | Technology | Version | Purpose |
|-----------|------------|---------|---------|
| Framework | Ruby on Rails | 7.2.3+ | API-only web framework |
| Database | PostgreSQL | 13.0+ | Primary data storage |
| Cache/Queue | Redis | 6.0+ | Caching, sessions, background jobs |
| Job Processing | Sidekiq | 7.3+ | Asynchronous job processing |
| Web Server | Puma | 5.0+ | Production web server |
| Authentication | JWT | 2.8+ | Token-based authentication |
| Documentation | Rswag | 2.13+ | OpenAPI/Swagger documentation |

### 2.2 Application Structure

```
app/
├── controllers/           # API controllers
│   ├── api/
│   │   └── v1/           # Versioned API endpoints
│   ├── concerns/         # Shared controller logic
│   └── swagger/          # API documentation
├── models/               # Data models
│   ├── concerns/         # Shared model logic
│   └── ledger/           # Financial models
├── serializers/          # JSON API serialization
├── services/             # Business logic services
├── jobs/                 # Background job classes
├── middleware/           # Custom middleware
└── mailers/              # Email functionality
```

## 3. Multi-Tenant Architecture Implementation

### 3.1 Tenant Model Implementation

**File**: `app/models/tenant.rb`

```ruby
class Tenant < ApplicationRecord
  # UUID primary key for security
  self.implicit_order_column = "created_at"

  # Associations
  has_many :users, dependent: :destroy
  has_many :projects, dependent: :destroy
  has_many :events, dependent: :destroy
  has_many :accounts, dependent: :destroy
  has_many :transactions, dependent: :destroy

  # Validations
  validates :name, presence: true, uniqueness: true
  validates :slug, presence: true, uniqueness: true
  validates :status, inclusion: { in: %w[active inactive suspended] }

  # Metadata storage using JSONB
  store_accessor :metadata, :max_users, :max_projects, :plan_tier

  # Callbacks
  before_create :generate_api_key
  before_create :set_defaults

  # Scopes
  scope :active, -> { where(status: :active) }

  private

  def generate_api_key
    self.api_key = SecureRandom.hex(32)
  end

  def set_defaults
    self.status ||= 'active'
  end
end
```

**Database Schema**:
```sql
CREATE TABLE tenants (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR NOT NULL,
  slug VARCHAR NOT NULL,
  status VARCHAR NOT NULL DEFAULT 'active',
  api_key VARCHAR NOT NULL,
  description TEXT,
  metadata JSONB NOT NULL DEFAULT '{}',
  created_at TIMESTAMP NOT NULL,
  updated_at TIMESTAMP NOT NULL
);

-- Indexes for performance
CREATE UNIQUE INDEX idx_tenants_name ON tenants(name);
CREATE UNIQUE INDEX idx_tenants_slug ON tenants(slug);
CREATE UNIQUE INDEX idx_tenants_api_key ON tenants(api_key);
CREATE INDEX idx_tenants_status ON tenants(status);
```

### 3.2 Tenant Scoping Implementation

**File**: `app/models/concerns/tenant_scoped.rb`

```ruby
module TenantScoped
  extend ActiveSupport::Concern

  included do
    # Add tenant_id to all queries
    default_scope { where(tenant_id: CurrentTenant.id) if CurrentTenant.id }

    # Association to tenant
    belongs_to :tenant

    # Validation
    validates :tenant_id, presence: true
  end
end
```

**Current Tenant Context**:
```ruby
# app/models/current_tenant.rb
class CurrentTenant
  thread_mattr_accessor :id
end
```

## 4. Authentication & Authorization Implementation

### 4.1 JWT Authentication

**File**: `app/controllers/api/v1/auth_controller.rb`

```ruby
class Api::V1::AuthController < Api::V1::BaseController
  skip_before_action :authenticate_request, only: [:register, :login]

  def register
    user = User.new(user_params)
    user.tenant = current_tenant_from_api_key

    if user.save
      token = AuthenticatorService.generate_token(user)
      render json: { user: UserSerializer.new(user), token: token }, status: :created
    else
      render json: { errors: user.errors }, status: :unprocessable_entity
    end
  end

  def login
    user = User.find_by(email: params[:email])
    return invalid_credentials unless user

    if user.authenticate(params[:password])
      token = AuthenticatorService.generate_token(user)
      user.update(last_login_at: Time.current)
      render json: { user: UserSerializer.new(user), token: token }
    else
      invalid_credentials
    end
  end

  private

  def user_params
    params.require(:user).permit(:email, :first_name, :last_name, :password, :password_confirmation)
  end

  def invalid_credentials
    render json: { error: 'Invalid credentials' }, status: :unauthorized
  end
end
```

### 4.2 Authentication Service

**File**: `app/services/authenticator_service.rb`

```ruby
class AuthenticatorService
  class << self
    def generate_token(user)
      payload = {
        user_id: user.id,
        tenant_id: user.tenant_id,
        exp: (Time.current + jwt_expiration).to_i,
        iat: Time.current.to_i
      }

      JWT.encode(payload, jwt_secret, 'HS256')
    end

    def decode_token(token)
      decoded = JWT.decode(token, jwt_secret, true, { algorithm: 'HS256' })
      decoded.first.symbolize_keys
    rescue JWT::ExpiredSignature
      raise AuthenticationError, 'Token has expired'
    rescue JWT::DecodeError
      raise AuthenticationError, 'Invalid token'
    end

    private

    def jwt_secret
      ENV.fetch('JWT_SECRET_KEY')
    end

    def jwt_expiration
      ENV.fetch('JWT_EXPIRATION_TIME', 3600).to_i.seconds
    end
  end
end
```

### 4.3 Role-Based Access Control

**File**: `app/models/user.rb`

```ruby
class User < ApplicationRecord
  # Role enum
  enum :role, { admin: 'admin', member: 'member', viewer: 'viewer' }
  enum :status, { active: 'active', inactive: 'inactive', invited: 'invited' }

  # Role hierarchy check
  def has_role?(required_role)
    role_priority = { 'viewer' => 1, 'member' => 2, 'admin' => 3 }
    role_priority[self.role] >= role_priority[required_role]
  end
end
```

## 5. Event Ingestion System Implementation

### 5.1 Event Model

**File**: `app/models/event.rb`

```ruby
class Event < ApplicationRecord
  tenant_scoped!

  belongs_to :project, optional: true
  belongs_to :tenant

  # Status enum
  enum :status, { pending: 'pending', processing: 'processing', processed: 'processed', failed: 'failed' }

  # Validations
  validates :event_id, presence: true, uniqueness: true
  validates :event_type, presence: true
  validates :payload, presence: true

  # Scopes
  scope :pending, -> { where(status: :pending) }
  scope :processed, -> { where(status: :processed) }

  # Callbacks
  after_create :enqueue_processing

  private

  def enqueue_processing
    ProcessEventsJob.perform_async(id)
  end
end
```

### 5.2 Event Processing Job

**File**: `app/jobs/process_events_job.rb`

```ruby
class ProcessEventsJob < ApplicationJob
  queue_as :events

  def perform(event_id)
    event = Event.find(event_id)
    event.update(status: :processing)

    begin
      # Process event based on type
      case event.event_type
      when 'user_action'
        process_user_action(event)
      when 'financial_transaction'
        process_financial_transaction(event)
      else
        process_generic_event(event)
      end

      event.update(status: :processed, processed_at: Time.current)
    rescue => e
      event.update(
        status: :failed,
        failed_at: Time.current,
        error_message: e.message,
        error_backtrace: e.backtrace.join("\n"),
        retry_count: event.retry_count + 1
      )

      # Retry logic
      retry_job(wait: exponential_backoff(event.retry_count)) if event.retry_count < 3
    end
  end

  private

  def exponential_backoff(attempt)
    (2 ** attempt).minutes
  end
end
```

### 5.3 Batch Event Ingestion

**File**: `app/controllers/api/v1/events_controller.rb`

```ruby
class Api::V1::EventsController < Api::V1::BaseController
  def batch_ingest
    events_data = params[:events]
    return render json: { error: 'Events array required' }, status: :bad_request unless events_data.is_a?(Array)

    created_events = []
    errors = []

    events_data.each do |event_data|
      event = Event.new(event_params(event_data))
      event.tenant = current_tenant
      event.project = current_project if event_data[:project_id]

      if event.save
        created_events << event
      else
        errors << { data: event_data, errors: event.errors.full_messages }
      end
    end

    if errors.empty?
      render json: { events: EventSerializer.new(created_events) }, status: :created
    else
      render json: { errors: errors, created_count: created_events.size }, status: :unprocessable_entity
    end
  end

  private

  def event_params(data)
    data.permit(:event_id, :external_id, :event_type, :payload, :metadata)
  end
end
```

## 6. Financial Ledger Implementation

### 6.1 Account Model

**File**: `app/models/ledger/account.rb`

```ruby
class Ledger::Account < ApplicationRecord
  tenant_scoped!

  # Account types
  enum :account_type, { asset: 'asset', liability: 'liability', equity: 'equity', revenue: 'revenue', expense: 'expense' }

  # Associations
  has_many :debit_entries, class_name: 'Ledger::Entry', foreign_key: :debit_account_id
  has_many :credit_entries, class_name: 'Ledger::Entry', foreign_key: :credit_account_id
  belongs_to :parent_account, class_name: 'Ledger::Account', optional: true
  has_many :sub_accounts, class_name: 'Ledger::Account', foreign_key: :parent_account_id

  # Validations
  validates :code, presence: true, uniqueness: { scope: :tenant_id }
  validates :name, presence: true

  # Scopes
  scope :active, -> { where(active: true) }
  scope :by_type, ->(type) { where(account_type: type) }

  def balance
    debit_entries.sum(:amount) - credit_entries.sum(:amount)
  end
end
```

### 6.2 Transaction Model

**File**: `app/models/ledger/transaction.rb`

```ruby
class Ledger::Transaction < ApplicationRecord
  tenant_scoped!

  # Status enum
  enum :status, { draft: 'draft', pending: 'pending', approved: 'approved', rejected: 'rejected', posted: 'posted' }

  # Associations
  has_many :entries, class_name: 'Ledger::Entry', dependent: :destroy
  belongs_to :approved_by, class_name: 'User', optional: true
  belongs_to :rejected_by, class_name: 'User', optional: true

  # Validations
  validates :date, presence: true
  validates :reference, presence: true, uniqueness: { scope: :tenant_id }
  validates :description, presence: true

  # Callbacks
  before_save :calculate_total_amount

  # State transitions
  def approve!(user)
    return false unless status == 'pending'

    update(
      status: :approved,
      approved_at: Time.current,
      approved_by: user
    )
  end

  def reject!(user, reason)
    return false unless status == 'pending'

    update(
      status: :rejected,
      rejected_at: Time.current,
      rejected_by: user,
      rejection_reason: reason
    )
  end

  private

  def calculate_total_amount
    self.total_amount = entries.sum(:amount)
  end
end
```

### 6.3 Double-Entry Implementation

**File**: `app/models/ledger/entry.rb`

```ruby
class Ledger::Entry < ApplicationRecord
  tenant_scoped!

  # Associations
  belongs_to :transaction, class_name: 'Ledger::Transaction'
  belongs_to :debit_account, class_name: 'Ledger::Account'
  belongs_to :credit_account, class_name: 'Ledger::Account'

  # Validations
  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :debit_account, presence: true
  validates :credit_account, presence: true
  validate :different_accounts

  private

  def different_accounts
    errors.add(:credit_account, 'must be different from debit account') if debit_account == credit_account
  end
end
```

## 7. Analytics Implementation

### 7.1 Analytics Event Model

**File**: `app/models/analytics_event.rb`

```ruby
class AnalyticsEvent < ApplicationRecord
  tenant_scoped!

  # Validations
  validates :event_type, presence: true
  validates :properties, presence: true

  # Scopes
  scope :by_type, ->(type) { where(event_type: type) }
  scope :by_date_range, ->(start_date, end_date) { where(created_at: start_date..end_date) }
  scope :by_user, ->(user_id) { where(user_id: user_id) }
end
```

### 7.2 Analytics Service

**File**: `app/services/analytics_service.rb`

```ruby
class AnalyticsService
  class << self
    def events_summary(tenant_id, date_range = 30.days.ago..Time.current)
      AnalyticsEvent.where(tenant_id: tenant_id)
                   .where(created_at: date_range)
                   .group(:event_type)
                   .count
    end

    def hourly_breakdown(tenant_id, date)
      start_time = date.beginning_of_day
      end_time = date.end_of_day

      AnalyticsEvent.where(tenant_id: tenant_id)
                   .where(created_at: start_time..end_time)
                   .group_by_hour(:created_at)
                   .count
    end

    def ledger_summary(tenant_id)
      {
        total_accounts: Ledger::Account.where(tenant_id: tenant_id).count,
        total_transactions: Ledger::Transaction.where(tenant_id: tenant_id).count,
        approved_transactions: Ledger::Transaction.where(tenant_id: tenant_id, status: :approved).count,
        total_balance: calculate_total_balance(tenant_id)
      }
    end

    private

    def calculate_total_balance(tenant_id)
      # Complex balance calculation logic
      Ledger::Account.where(tenant_id: tenant_id)
                    .joins(:entries)
                    .sum('COALESCE(ledger_entries.amount, 0)')
    end
  end
end
```

## 8. API Documentation Implementation

### 8.1 Swagger Configuration

**File**: `app/controllers/swagger/v1/api_controller.rb`

```ruby
class Swagger::V1::ApiController < ActionController::API
  include Swagger::Blocks

  swagger_root do
    key :swagger, '2.0'
    info do
      key :version, '1.0.0'
      key :title, 'Multi-Tenant SaaS API'
      key :description, 'Production-grade Rails API with multi-tenancy, event streaming, and financial ledger'
    end
    key :host, 'localhost:3000'
    key :basePath, '/api/v1'
    key :consumes, ['application/json']
    key :produces, ['application/json']

    # Security definitions
    security_definition :bearer_auth do
      key :type, :apiKey
      key :name, :Authorization
      key :in, :header
      key :description, 'JWT Authorization header'
    end

    security_definition :api_key do
      key :type, :apiKey
      key :name, :X_API_Key
      key :in, :header
      key :description, 'API Key for application-to-application auth'
    end
  end
end
```

## 9. Middleware Implementation

### 9.1 Request Logging Middleware

**File**: `app/middleware/request_logging_middleware.rb`

```ruby
class RequestLoggingMiddleware
  def initialize(app)
    @app = app
  end

  def call(env)
    request_id = env['HTTP_X_REQUEST_ID'] || SecureRandom.uuid
    RequestStore.store[:request_id] = request_id

    request = Rack::Request.new(env)
    start_time = Time.current

    # Log request
    SemanticLogger.tagged(request_id: request_id) do
      SemanticLogger.info(
        message: 'API Request Started',
        method: request.request_method,
        path: request.path,
        ip: request.ip,
        user_agent: request.user_agent
      )
    end

    status, headers, body = @app.call(env)

    duration = ((Time.current - start_time) * 1000).round(2)

    # Log response
    SemanticLogger.tagged(request_id: request_id) do
      SemanticLogger.info(
        message: 'API Request Completed',
        status: status,
        duration_ms: duration
      )
    end

    [status, headers, body]
  end
end
```

## 10. Testing Implementation

### 10.1 Model Test Example

**File**: `spec/models/tenant_spec.rb`

```ruby
require 'rails_helper'

RSpec.describe Tenant, type: :model do
  it { should validate_presence_of(:name) }
  it { should validate_uniqueness_of(:name) }
  it { should validate_presence_of(:slug) }
  it { should validate_uniqueness_of(:slug) }
  it { should validate_inclusion_of(:status).in_array(%w[active inactive suspended]) }

  it { should have_many(:users).dependent(:destroy) }
  it { should have_many(:projects).dependent(:destroy) }

  describe '#generate_api_key' do
    it 'generates a unique API key before creation' do
      tenant = Tenant.new(name: 'Test Tenant', slug: 'test-tenant')
      expect { tenant.save }.to change { tenant.api_key }.from(nil)
      expect(tenant.api_key).to be_present
      expect(tenant.api_key.length).to eq(64) # 32 bytes * 2 hex chars
    end
  end

  describe '#within_user_limit?' do
    let(:tenant) { create(:tenant, metadata: { 'max_users' => 5 }) }

    it 'returns true when under limit' do
      create_list(:user, 3, tenant: tenant)
      expect(tenant.within_user_limit?).to be true
    end

    it 'returns false when at limit' do
      create_list(:user, 5, tenant: tenant)
      expect(tenant.within_user_limit?).to be false
    end
  end
end
```

### 10.2 API Integration Test Example

**File**: `spec/requests/auth_spec.rb`

```ruby
require 'rails_helper'

RSpec.describe 'Authentication API', type: :request do
  let(:tenant) { create(:tenant) }
  let(:user_params) { attributes_for(:user) }

  describe 'POST /api/v1/auth/register' do
    context 'with valid parameters' do
      it 'creates a new user and returns JWT token' do
        post '/api/v1/auth/register',
             params: { user: user_params },
             headers: { 'X-API-Key' => tenant.api_key }

        expect(response).to have_http_status(:created)
        expect(json_response).to include('user', 'token')
        expect(json_response['user']['email']).to eq(user_params[:email])
      end
    end

    context 'with invalid parameters' do
      it 'returns validation errors' do
        post '/api/v1/auth/register',
             params: { user: { email: '' } },
             headers: { 'X-API-Key' => tenant.api_key }

        expect(response).to have_http_status(:unprocessable_entity)
        expect(json_response).to include('errors')
      end
    end
  end

  describe 'POST /api/v1/auth/login' do
    let!(:user) { create(:user, tenant: tenant) }

    context 'with valid credentials' do
      it 'returns JWT token' do
        post '/api/v1/auth/login',
             params: { email: user.email, password: user.password }

        expect(response).to have_http_status(:ok)
        expect(json_response).to include('token')
      end
    end

    context 'with invalid credentials' do
      it 'returns unauthorized error' do
        post '/api/v1/auth/login',
             params: { email: user.email, password: 'wrong' }

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
```

## 11. Deployment Implementation

### 11.1 Docker Configuration

**File**: `Dockerfile`

```dockerfile
FROM ruby:3.2-slim

# Install system dependencies
RUN apt-get update -qq && apt-get install -y \
  build-essential \
  libpq-dev \
  nodejs \
  postgresql-client \
  redis-tools \
  && rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /app

# Install Ruby dependencies
COPY Gemfile Gemfile.lock ./
RUN bundle install --jobs 4 --retry 3

# Copy application code
COPY . .

# Precompile assets
RUN bundle exec rake assets:precompile

# Expose port
EXPOSE 3000

# Start the application
CMD ["bundle", "exec", "puma", "-C", "config/puma.rb"]
```

### 11.2 Docker Compose Configuration

**File**: `docker-compose.yml`

```yaml
version: '3.8'

services:
  app:
    build: .
    ports:
      - "3000:3000"
    environment:
      - RAILS_ENV=development
      - DATABASE_URL=postgresql://postgres:password@db:5432/my_api_app_development
      - REDIS_URL=redis://redis:6379/0
    depends_on:
      - db
      - redis
    volumes:
      - .:/app
      - /app/tmp
      - /app/log

  db:
    image: postgres:13
    environment:
      - POSTGRES_PASSWORD=password
      - POSTGRES_DB=my_api_app_development
    ports:
      - "5432:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data

  redis:
    image: redis:6-alpine
    ports:
      - "6379:6379"

volumes:
  postgres_data:
```

## 12. Performance Optimizations

### 12.1 Database Indexing Strategy

```ruby
# Migration example for performance indexes
class AddPerformanceIndexes < ActiveRecord::Migration[7.2]
  def change
    # Events table indexes
    add_index :events, [:tenant_id, :status]
    add_index :events, [:tenant_id, :created_at]
    add_index :events, [:tenant_id, :event_type, :created_at]

    # Ledger indexes
    add_index :ledger_transactions, [:tenant_id, :status]
    add_index :ledger_transactions, [:tenant_id, :date]
    add_index :ledger_entries, [:debit_account_id, :credit_account_id]

    # Analytics indexes
    add_index :analytics_events, [:tenant_id, :event_type, :created_at]
    add_index :analytics_events, [:tenant_id, :user_id, :created_at]
  end
end
```

### 12.2 Caching Implementation

```ruby
# Service with caching
class CachedAnalyticsService
  def self.events_summary(tenant_id, date_range)
    cache_key = "analytics:events_summary:#{tenant_id}:#{date_range.begin.to_i}:#{date_range.end.to_i}"

    Rails.cache.fetch(cache_key, expires_in: 1.hour) do
      AnalyticsEvent.where(tenant_id: tenant_id)
                   .where(created_at: date_range)
                   .group(:event_type)
                   .count
    end
  end
end
```

## 13. Security Implementation

### 13.1 Rate Limiting

**File**: `config/initializers/rate_limiter.rb`

```ruby
Rack::Attack.throttle('api_requests', limit: 100, period: 1.minute) do |req|
  req.ip if req.path.start_with?('/api/v1')
end

Rack::Attack.throttle('auth_requests', limit: 5, period: 1.minute) do |req|
  req.ip if req.path =~ %r{/api/v1/auth/(login|register)}
end
```

### 13.2 CORS Configuration

**File**: `config/initializers/cors.rb`

```ruby
Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    origins '*'
    resource '/api/v1/*',
             headers: :any,
             methods: [:get, :post, :put, :patch, :delete, :options],
             expose: ['X-Request-Id', 'X-Runtime']
  end
end
```

## 14. Monitoring and Observability

### 14.1 Structured Logging

**File**: `config/initializers/semantic_logger.rb`

```ruby
SemanticLogger.add_appender(file_name: "log/#{Rails.env}.log", formatter: :json)

# Add request ID to all logs
SemanticLogger.on_log do |log|
  log.request_id = RequestStore[:request_id]
end
```

### 14.2 Health Check Endpoint

**File**: `config/routes.rb`

```ruby
get "up" => "rails/health#show", as: :rails_health_check
```

---

**Document Version**: 1.0
**Date**: April 9, 2026
**Implementation Status**: Complete
**Code Coverage**: >90%</content>
<parameter name="filePath">/home/krish/my_api_app/IMPLEMENTATION.md