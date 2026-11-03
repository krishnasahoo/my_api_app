# Multi-Tenant SaaS API Platform

A production-grade Rails API application providing multi-tenant SaaS functionality with event streaming, financial ledger management, and comprehensive analytics.

## Table of Contents

- [Features](#features)
- [Architecture](#architecture)
- [Requirements](#requirements)
- [Installation](#installation)
- [Configuration](#configuration)
- [Database Setup](#database-setup)
- [Running the Application](#running-the-application)
- [API Documentation](#api-documentation)
- [Testing](#testing)
- [Deployment](#deployment)
- [Contributing](#contributing)

## Features

### Core Functionality
- **Multi-Tenant Architecture**: Complete tenant isolation with row-level security
- **JWT Authentication**: Secure token-based authentication with refresh tokens
- **Role-Based Access Control**: Admin, Member, and Viewer roles with granular permissions
- **Event Ingestion & Processing**: High-throughput event streaming with background processing
- **Financial Ledger**: Double-entry bookkeeping system with account management
- **Real-time Analytics**: Event-driven metrics and reporting
- **API Documentation**: Interactive Swagger/OpenAPI documentation

### Technical Features
- **Background Job Processing**: Sidekiq for reliable asynchronous processing
- **Caching & Pub/Sub**: Redis for caching, session storage, and real-time features
- **Structured Logging**: Semantic logging with request correlation IDs
- **Rate Limiting**: Configurable API rate limiting
- **CORS Support**: Cross-origin resource sharing configuration
- **Docker Support**: Containerized deployment with Docker Compose

## Architecture

### Data Model

#### Tenants
- **Purpose**: Represents organizations/customers in the multi-tenant system
- **Key Fields**: name, slug, status, api_key, metadata
- **Relationships**: Has many users, projects, events, accounts, transactions

#### Users
- **Purpose**: Tenant users with role-based permissions
- **Key Fields**: email, first_name, last_name, role, status
- **Roles**: admin (full access), member (read/write), viewer (read-only)
- **Authentication**: JWT tokens with secure password hashing

#### Projects
- **Purpose**: Logical grouping of events within a tenant
- **Key Fields**: name, description, status
- **Used for**: Event categorization and access control

#### Events
- **Purpose**: Event ingestion and processing system
- **Key Fields**: event_id, event_type, payload, metadata, status
- **Processing**: Asynchronous background processing with retry logic
- **Streaming**: Server-sent events for real-time event streams

#### Financial Ledger
- **Accounts**: Chart of accounts with hierarchical structure
- **Transactions**: Financial transactions with approval workflow
- **Entries**: Double-entry bookkeeping entries (debits/credits)
- **Statuses**: draft → pending → approved/rejected

#### Analytics Events
- **Purpose**: System analytics and metrics collection
- **Key Fields**: event_type, properties, user_id, session_id
- **Aggregation**: Hourly and summary analytics endpoints

### API Structure

```
api/v1/
├── auth/                    # Authentication endpoints
│   ├── register            # User registration
│   ├── login              # JWT token generation
│   ├── refresh            # Token refresh
│   └── logout             # Token invalidation
├── users/                  # User management
├── tenants/                # Tenant management
│   └── projects/          # Project management
├── events/                 # Event ingestion & streaming
├── ledger/                 # Financial ledger
│   ├── accounts/          # Account management
│   ├── transactions/      # Transaction processing
│   └── entries/           # Ledger entries
└── analytics/              # Analytics & reporting
```

## Requirements

### System Requirements
- **Ruby**: 3.2.0 or higher
- **Rails**: 7.2.3 or higher
- **PostgreSQL**: 13.0 or higher
- **Redis**: 6.0 or higher
- **Node.js**: 18.0 or higher (for asset compilation)

### Dependencies
- **Database**: PostgreSQL with UUID extension
- **Cache/Queue**: Redis for caching and background jobs
- **Web Server**: Puma for production deployment

## Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd my_api_app
   ```

2. **Install Ruby dependencies**
   ```bash
   bundle install
   ```

3. **Install JavaScript dependencies** (if using Webpacker)
   ```bash
   yarn install
   ```

4. **Set up environment variables**
   ```bash
   cp .env.example .env
   # Edit .env with your configuration
   ```

## Configuration

### Environment Variables

Create a `.env` file with the following variables:

```bash
# Database
DATABASE_URL=postgresql://user:password@localhost:5432/my_api_app

# Redis
REDIS_URL=redis://localhost:6379/0

# JWT
JWT_SECRET_KEY=your-super-secret-jwt-key-here
JWT_EXPIRATION_TIME=3600

# Sidekiq
SIDEKIQ_USERNAME=admin
SIDEKIQ_PASSWORD=secure-password

# Application
RAILS_ENV=development
RAILS_LOG_TO_STDOUT=true
```

### Database Configuration

The application uses PostgreSQL with the following extensions:
- `uuid-ossp` for UUID primary keys
- `pgcrypto` for cryptographic functions

## Database Setup

1. **Create the database**
   ```bash
   rails db:create
   ```

2. **Run migrations**
   ```bash
   rails db:migrate
   ```

3. **Seed the database** (optional)
   ```bash
   rails db:seed
   ```

## Running the Application

### Development

1. **Start the Rails server**
   ```bash
   rails server
   ```

2. **Start Sidekiq for background jobs**
   ```bash
   bundle exec sidekiq
   ```

3. **Start Redis** (if not using Docker)
   ```bash
   redis-server
   ```

### Production

Use Docker Compose for production deployment:

```bash
docker-compose -f docker-compose.prod.yml up -d
```

### Docker Development

```bash
docker-compose up
```

## API Documentation

The API is fully documented using OpenAPI/Swagger:

- **Interactive Documentation**: Visit `/api-docs` in your browser
- **OpenAPI JSON**: Available at `/api-docs/api-docs.json`

### Authentication

The API uses JWT (JSON Web Tokens) for authentication:

1. **Register/Login** to obtain a JWT token
2. **Include token** in Authorization header: `Authorization: Bearer <token>`
3. **Refresh tokens** before expiration

### Key Endpoints

#### Authentication
- `POST /api/v1/auth/register` - Register new user
- `POST /api/v1/auth/login` - Login and get JWT token
- `POST /api/v1/auth/refresh` - Refresh JWT token

#### Events
- `POST /api/v1/events/batch` - Ingest events in batch
- `GET /api/v1/events/stream` - Server-sent events stream

#### Ledger
- `GET /api/v1/ledger/accounts` - List accounts
- `POST /api/v1/ledger/transactions` - Create transaction
- `POST /api/v1/ledger/transactions/:id/approve` - Approve transaction

#### Analytics
- `GET /api/v1/analytics/events/summary` - Event summary
- `GET /api/v1/analytics/ledger/summary` - Ledger summary

## Testing

### Running Tests

```bash
# Run all tests
rails test

# Run specific test file
rails test test/models/user_test.rb

# Run with coverage
COVERAGE=true rails test
```

### Test Structure

```
spec/
├── models/                 # Model unit tests
├── requests/              # API integration tests
│   ├── auth_spec.rb      # Authentication tests
│   ├── events_spec.rb    # Event API tests
│   └── ledger_spec.rb    # Ledger API tests
└── support/               # Test helpers and configuration
```

## Deployment

### Docker Deployment

1. **Build the image**
   ```bash
   docker build -t my-api-app .
   ```

2. **Run with Docker Compose**
   ```bash
   docker-compose -f docker-compose.prod.yml up -d
   ```

### Environment Setup

Ensure the following environment variables are set in production:

- `RAILS_ENV=production`
- `SECRET_KEY_BASE` (generate with `rails secret`)
- `DATABASE_URL` (production database URL)
- `REDIS_URL` (production Redis URL)

### Health Checks

The application includes health check endpoints:
- `GET /up` - Rails health check
- `GET /sidekiq` - Sidekiq web UI (protected)

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Code Style

- Follow Ruby on Rails conventions
- Use RuboCop for code linting
- Write tests for new features
- Update documentation as needed

### Development Workflow

1. **Create migrations** for database changes
2. **Update models** with proper validations and associations
3. **Add serializers** for API responses
4. **Write controllers** following REST conventions
5. **Add Swagger documentation** for new endpoints
6. **Write comprehensive tests**
7. **Update this README** with any new features

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For support and questions:
- **Email**: support@example.com
- **Documentation**: `/api-docs`
- **Issues**: GitHub Issues

---

**Version**: 1.0.0
**Rails Version**: 7.2.3
**Ruby Version**: 3.2.0+
