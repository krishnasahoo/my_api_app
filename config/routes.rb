Rails.application.routes.draw do
  # ==================== Health Check ====================
  get "up" => "rails/health#show", as: :rails_health_check

  # ==================== Sidekiq Web UI ====================
  require "sidekiq/web"
  Sidekiq::Web.use Rack::Auth::Basic do |username, password|
    username == ENV.fetch("SIDEKIQ_USERNAME", "admin") &&
    password == ENV.fetch("SIDEKIQ_PASSWORD", "password")
  end
  mount Sidekiq::Web => "/sidekiq"

  # ==================== Swagger/OpenAPI Documentation ====================
  mount Rswag::Ui::Engine => "/api-docs"
  mount Rswag::Api::Engine => "/api-docs"

  # ==================== API Routes (Versioned) ====================
  namespace :api do
    namespace :v1 do
      # ==================== Authentication ====================
      post "auth/register", to: "auth#register"
      post "auth/login", to: "auth#login"
      post "auth/refresh", to: "auth#refresh"
      post "auth/logout", to: "auth#logout"

      # ==================== Users ====================
      resources :users, only: [:index, :show, :update] do
        member do
          patch :change_password
          patch :update_role
        end
      end

      # ==================== Tenants ====================
      resources :tenants, only: [:show, :update] do
        resources :projects, only: [:index, :create, :show, :update, :destroy]
      end

      # ==================== Events Ingestion ====================
      post "events/batch", to: "events#batch_ingest"
      resources :events, only: [:index, :show] do
        collection do
          get :stream  # Server-sent events endpoint
        end
      end

      # ==================== Financial Ledger ====================
      namespace :ledger do
        resources :accounts, only: [:index, :create, :show] do
          member do
            get :balance
            get :transactions
          end
        end
        
        resources :transactions, only: [:create, :index, :show] do
          member do
            get :entries
            post :approve  # For pending transactions
            post :reject
          end
        end

        resources :entries, only: [:index, :show]
      end

      # ==================== Metrics & Analytics ====================
      namespace :analytics do
        get "events/summary", to: "events#summary"
        get "events/hourly", to: "events#hourly_breakdown"
        get "ledger/summary", to: "ledger#summary"
      end
    end
  end
end
