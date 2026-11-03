# ==================== Swagger/OpenAPI Documentation ====================
# API documentation for the multi-tenant SaaS platform
# Visit /api-docs to view the interactive documentation

class Swagger::V1::ApiController < ActionController::API
  include Swagger::Blocks

  swagger_root do
    key :swagger, '2.0'
    info do
      key :version, '1.0.0'
      key :title, 'Multi-Tenant SaaS API'
      key :description, 'Production-grade Rails API with multi-tenancy, event streaming, and financial ledger'
      contact do
        key :name, 'API Support'
        key :email, 'support@example.com'
      end
      license do
        key :name, 'MIT'
      end
    end
    key :host, 'localhost:3000'
    key :basePath, '/api/v1'
    key :consumes, ['application/json']
    key :produces, ['application/json']

    security_definition :bearer_auth do
      key :type, :apiKey
      key :name, :Authorization
      key :in, :header
      key :description, 'JWT Authorization header using the Bearer scheme. Example: "Authorization: Bearer {token}"'
    end

    security_definition :api_key do
      key :type, :apiKey
      key :name, :X-API-Key
      key :in, :header
      key :description, 'API Key for application-to-application authentication'
    end
  end

  # ==================== Authentication ====================
  swagger_path '/auth/register' do
    operation :post do
      key :summary, 'Register a new user'
      key :description, 'Create a new user account and return JWT token'
      key :operationId, 'registerUser'
      key :tags, ['Authentication']

      parameter do
        key :name, :user
        key :in, :body
        key :description, 'User registration data'
        key :required, true
        schema do
          key :type, :object
          property :email do
            key :type, :string
            key :format, :email
            key :example, 'user@example.com'
          end
          property :password do
            key :type, :string
            key :minLength, 8
            key :example, 'SecurePassword123!'
          end
          property :first_name do
            key :type, :string
            key :example, 'John'
          end
          property :last_name do
            key :type, :string
            key :example, 'Doe'
          end
          property :role do
            key :type, :string
            key :enum, ['admin', 'member', 'viewer']
            key :default, 'member'
          end
        end
      end

      response 201 do
        key :description, 'User registered successfully'
        schema do
          key :type, :object
          property :success do
            key :type, :boolean
            key :example, true
          end
          property :data do
            key :type, :object
            property :user do
              key :'$ref', :User
            end
            property :token do
              key :type, :string
              key :description, 'JWT token for authentication'
            end
          end
        end
      end

      response 422 do
        key :description, 'Validation error'
        schema do
          key :'$ref', :ErrorResponse
        end
      end
    end
  end

  swagger_path '/auth/login' do
    operation :post do
      key :summary, 'User login'
      key :description, 'Authenticate user and return JWT token'
      key :operationId, 'loginUser'
      key :tags, ['Authentication']

      parameter do
        key :name, :email
        key :in, :query
        key :description, 'User email'
        key :required, true
        key :type, :string
        key :format, :email
      end

      parameter do
        key :name, :password
        key :in, :query
        key :description, 'User password'
        key :required, true
        key :type, :string
      end

      parameter do
        key :name, :tenant_id
        key :in, :query
        key :description, 'Tenant ID (UUID)'
        key :required, true
        key :type, :string
        key :format, :uuid
      end

      response 200 do
        key :description, 'Login successful'
        schema do
          key :type, :object
          property :success do
            key :type, :boolean
            key :example, true
          end
          property :data do
            key :type, :object
            property :user do
              key :'$ref', :User
            end
            property :tenant do
              key :'$ref', :Tenant
            end
            property :token do
              key :type, :string
              key :description, 'JWT token for authentication'
            end
          end
        end
      end

      response 401 do
        key :description, 'Invalid credentials'
        schema do
          key :'$ref', :ErrorResponse
        end
      end
    end
  end

  # ==================== Events ====================
  swagger_path '/events/batch' do
    operation :post do
      key :summary, 'Ingest batch of events'
      key :description, 'Accept and queue multiple events for asynchronous processing'
      key :operationId, 'ingestEvents'
      key :tags, ['Events']
      security do
        key :bearer_auth, []
      end

      parameter do
        key :name, :events
        key :in, :body
        key :description, 'Array of events to ingest'
        key :required, true
        schema do
          key :type, :array
          items do
            key :type, :object
            property :id do
              key :type, :string
              key :format, :uuid
              key :description, 'External event ID'
            end
            property :type do
              key :type, :string
              key :example, 'user.created'
              key :description, 'Event type identifier'
            end
            property :data do
              key :type, :object
              key :description, 'Event payload data'
              key :example, { user_id: 'uuid', email: 'user@example.com' }
            end
            property :metadata do
              key :type, :object
              key :description, 'Optional metadata'
              key :example, { source: 'mobile', version: '1.0' }
            end
          end
        end
      end

      parameter do
        key :name, :project_id
        key :in, :query
        key :description, 'Optional project ID to associate events with'
        key :type, :string
        key :format, :uuid
      end

      response 202 do
        key :description, 'Events queued for processing'
        schema do
          key :type, :object
          property :success do
            key :type, :boolean
            key :example, true
          end
          property :data do
            key :type, :object
            property :count do
              key :type, :integer
              key :example, 3
            end
            property :event_ids do
              key :type, :array
              items do
                key :type, :string
                key :format, :uuid
              end
            end
          end
        end
      end

      response 400 do
        key :description, 'Invalid request'
        schema do
          key :'$ref', :ErrorResponse
        end
      end
    end
  end

  # ==================== Ledger ====================
  swagger_path '/ledger/transactions' do
    operation :post do
      key :summary, 'Create transaction'
      key :description, 'Create a new double-entry transaction with debits and credits'
      key :operationId, 'createTransaction'
      key :tags, ['Ledger']
      security do
        key :bearer_auth, []
      end

      parameter do
        key :name, :transaction
        key :in, :body
        key :description, 'Transaction data'
        key :required, true
        schema do
          key :type, :object
          property :date do
            key :type, :string
            key :format, :date
            key :example, '2024-01-15'
          end
          property :reference do
            key :type, :string
            key :example, 'TXN-001'
          end
          property :description do
            key :type, :string
            key :example, 'Product sales revenue'
          end
          property :entries do
            key :type, :array
            key :description, 'Debit and credit entries'
            items do
              key :type, :object
              property :account_id do
                key :type, :string
                key :format, :uuid
              end
              property :debit_amount do
                key :type, :number
                key :format, :decimal
                key :example, 1000.00
              end
              property :credit_amount do
                key :type, :number
                key :format, :decimal
                key :example, 0.00
              end
            end
          end
        end
      end

      response 201 do
        key :description, 'Transaction created successfully'
        schema do
          key :type, :object
          property :success do
            key :type, :boolean
            key :example, true
          end
          property :data do
            key :'$ref', :Transaction
          end
        end
      end

      response 422 do
        key :description, 'Validation error'
        schema do
          key :'$ref', :ErrorResponse
        end
      end
    end
  end

  # ==================== Models ====================
  swagger_schema :User do
    key :required, [:id, :email, :first_name, :last_name, :role, :status]
    property :id do
      key :type, :string
      key :format, :uuid
    end
    property :email do
      key :type, :string
      key :format, :email
    end
    property :first_name do
      key :type, :string
    end
    property :last_name do
      key :type, :string
    end
    property :full_name do
      key :type, :string
    end
    property :role do
      key :type, :string
      key :enum, ['admin', 'member', 'viewer']
    end
    property :status do
      key :type, :string
      key :enum, ['active', 'inactive', 'invited']
    end
    property :last_login_at do
      key :type, :string
      key :format, :dateTime
    end
    property :created_at do
      key :type, :string
      key :format, :dateTime
    end
  end

  swagger_schema :Tenant do
    key :required, [:id, :name, :slug, :status]
    property :id do
      key :type, :string
      key :format, :uuid
    end
    property :name do
      key :type, :string
    end
    property :slug do
      key :type, :string
    end
    property :status do
      key :type, :string
      key :enum, ['active', 'inactive', 'suspended']
    end
    property :plan_tier do
      key :type, :string
      key :enum, ['free', 'pro', 'enterprise']
    end
    property :created_at do
      key :type, :string
      key :format, :dateTime
    end
  end

  swagger_schema :Transaction do
    key :required, [:id, :date, :reference, :description, :status]
    property :id do
      key :type, :string
      key :format, :uuid
    end
    property :date do
      key :type, :string
      key :format, :date
    end
    property :reference do
      key :type, :string
    end
    property :description do
      key :type, :string
    end
    property :status do
      key :type, :string
      key :enum, ['draft', 'pending', 'approved', 'rejected']
    end
    property :total_debits do
      key :type, :number
      key :format, :decimal
    end
    property :total_credits do
      key :type, :number
      key :format, :decimal
    end
    property :created_at do
      key :type, :string
      key :format, :dateTime
    end
  end

  swagger_schema :ErrorResponse do
    key :required, [:success, :error]
    property :success do
      key :type, :boolean
      key :example, false
    end
    property :error do
      key :type, :string
      key :example, 'Validation failed'
    end
    property :errors do
      key :type, :array
      items do
        key :type, :string
      end
    end
  end
end