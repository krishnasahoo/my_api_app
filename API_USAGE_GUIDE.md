# Multi-Tenant SaaS API - Complete Usage Guide

## Table of Contents
1. [Prerequisites](#prerequisites)
2. [API Overview](#api-overview)
3. [Getting Started](#getting-started)
4. [Step-by-Step Guide](#step-by-step-guide)
5. [Advanced Usage](#advanced-usage)
6. [Troubleshooting](#troubleshooting)
7. [API Reference](#api-reference)

## Prerequisites

### System Requirements
- **Rails API Server**: Running on `http://localhost:3000`
- **PostgreSQL Database**: Properly configured and seeded
- **Redis**: For caching and background jobs
- **Postman**: For API testing (or any HTTP client)

### Required Setup
1. **Environment Variables**: Ensure these are set in your `.env` file:
   ```bash
   DATABASE_URL=postgresql://user:password@localhost:5432/my_api_app
   REDIS_URL=redis://localhost:6379/0
   JWT_SECRET_KEY=your-super-secret-jwt-key-here
   ```

2. **Database Setup**:
   ```bash
   rails db:create
   rails db:migrate
   rails db:seed  # If available
   ```

3. **Start Services**:
   ```bash
   # Terminal 1: Start Rails server
   rails server

   # Terminal 2: Start background jobs
   bundle exec sidekiq

   # Terminal 3: Start Redis (if not using Docker)
   redis-server
   ```

## API Overview

### Architecture
- **Multi-Tenant**: Complete data isolation between organizations
- **JWT Authentication**: Secure token-based authentication
- **RESTful Design**: Standard HTTP methods and status codes
- **JSON API**: Consistent request/response format
- **Role-Based Access**: Admin, Member, and Viewer permissions

### Key Concepts
- **Tenants**: Organizations/customers using the platform
- **Users**: Individuals belonging to tenants with specific roles
- **Projects**: Logical groupings for events within a tenant
- **Events**: Data ingestion and processing system
- **Ledger**: Financial double-entry bookkeeping system

### Authentication Methods
1. **API Key**: For tenant identification during registration
2. **JWT Token**: For authenticated API requests

## Getting Started

### 1. Import Postman Collection
1. Open Postman
2. Click "Import" button
3. Select "File" tab
4. Choose `MultiTenant_SaaS_API.postman_collection.json`
5. Click "Import"

### 2. Configure Environment Variables
1. In Postman, create a new environment called "Multi-Tenant SaaS API"
2. Add these variables:
   - `base_url`: `http://localhost:3000`
   - `api_key`: Your tenant's API key (get this from your tenant admin)
   - `jwt_token`: (will be set automatically)
   - `tenant_id`: (will be set automatically)
   - `user_id`: (will be set automatically)
   - `project_id`: (will be set automatically)

### 3. Get Your API Key
- Contact your tenant administrator to get the API key
- This key is used in the `X-API-Key` header for user registration
- Each tenant has a unique API key for security

## Step-by-Step Guide

### Step 1: Health Check
**Purpose**: Verify the API is running and accessible

1. In Postman, select the "1. Health Check" folder
2. Run the "Health Check" request
3. Expected response: `200 OK` with status information

### Step 2: User Registration
**Purpose**: Create your first user account

1. Go to "2. Authentication" → "Register New User"
2. Update the request body with your information:
   ```json
   {
     "email": "your.email@example.com",
     "password": "SecurePassword123!",
     "first_name": "YourFirstName",
     "last_name": "YourLastName",
     "role": "admin"
   }
   ```
3. Set the `X-API-Key` header to your tenant's API key
4. Send the request
5. **Expected**: `201 Created` with user data and JWT token
6. **Note**: The JWT token is automatically saved to your Postman environment

### Step 3: Verify Authentication
**Purpose**: Test that your JWT token works

1. Go to "3. User Management" → "Get Current User Profile"
2. Ensure the `Authorization: Bearer {{jwt_token}}` header is set
3. Send the request
4. **Expected**: `200 OK` with your user profile data

> Note: The login request requires `tenant_id` because users are scoped by tenant. When you register, the response includes tenant details and `tenant_id`.

### Step 4: Explore Tenant Information
**Purpose**: Understand your tenant's configuration

1. Go to "4. Tenant Management" → "Get Tenant Information"
2. Send the request (uses saved tenant_id)
3. **Expected**: `200 OK` with tenant details including limits and settings

### Step 5: Create Your First Project
**Purpose**: Set up a project for organizing events

1. Go to "5. Project Management" → "Create Project (Admin Only)"
2. Update the request body:
   ```json
   {
     "name": "My First Project",
     "description": "A project for testing event ingestion"
   }
   ```
3. Send the request
4. **Expected**: `201 Created` with project details
5. **Note**: Project ID is automatically saved to your environment

### Step 6: Ingest Events
**Purpose**: Send data to the event processing system

1. Go to "6. Event Management" → "Batch Event Ingestion"
2. The request includes sample events - modify as needed:
   ```json
   {
     "events": [
       {
         "event_id": "evt_001",
         "event_type": "user_action",
         "payload": {
           "action": "login",
           "user_id": "{{user_id}}",
           "timestamp": "2024-01-15T10:30:00Z"
         },
         "metadata": {
           "source": "web_app",
           "version": "1.0"
         },
         "project_id": "{{project_id}}"
       }
     ]
   }
   ```
3. Send the request
4. **Expected**: `200 OK` with success confirmation
5. **Note**: Events are processed asynchronously via background jobs

### Step 7: Set Up Financial Ledger
**Purpose**: Create accounts for financial tracking

1. Go to "7. Financial Ledger" → "Create Account"
2. Create essential accounts:
   ```json
   // Asset Account
   {
     "code": "1000",
     "name": "Cash",
     "account_type": "asset",
     "description": "Primary cash account"
   }
   ```
   ```json
   // Expense Account
   {
     "code": "5000",
     "name": "Office Supplies",
     "account_type": "expense",
     "description": "Office supplies expenses"
   }
   ```

### Step 8: Record Financial Transactions
**Purpose**: Demonstrate double-entry bookkeeping

1. Go to "7. Financial Ledger" → "Create Transaction"
2. Create a sample transaction:
   ```json
   {
     "date": "2024-01-15",
     "reference": "TXN-001",
     "description": "Office supplies purchase",
     "entries_attributes": [
       {
         "debit_account_id": 2,  // Office Supplies (expense)
         "credit_account_id": 1, // Cash (asset)
         "amount": 150.00
       }
     ]
   }
   ```
3. Send the request
4. **Expected**: `201 Created` with transaction details

### Step 9: View Analytics
**Purpose**: Monitor system usage and performance

1. Go to "8. Analytics" → "Events Summary"
2. Send the request to see event statistics
3. Try "Ledger Summary" to view financial metrics
4. **Expected**: `200 OK` with aggregated data

### Step 10: User Management (Admin Only)
**Purpose**: Manage additional users in your tenant

1. First, register additional users as admin
2. Go to "3. User Management" → "Update User Role (Admin Only)"
3. Change user roles as needed:
   ```json
   {
     "role": "member"
   }
   ```

## Advanced Usage

### Event Streaming
**Purpose**: Real-time event consumption

1. Go to "6. Event Management" → "List Events" → "stream"
2. This endpoint provides Server-Sent Events for real-time updates
3. Use tools like `curl` or browser EventSource API:
   ```bash
   curl -H "Authorization: Bearer YOUR_JWT_TOKEN" \
        -H "Accept: text/event-stream" \
        http://localhost:3000/api/v1/events/stream
   ```

### Batch Processing
**Purpose**: Efficient bulk data operations

1. Use the batch event ingestion for high-volume data
2. Monitor Sidekiq dashboard at `/sidekiq` for job processing
3. Check event status and processing results

### Financial Reporting
**Purpose**: Advanced financial analytics

1. Use account balance endpoints for real-time balances
2. Implement transaction approval workflows for compliance
3. Generate reports using the analytics endpoints

### Multi-Tenant Operations
**Purpose**: Managing multiple organizations

1. Each tenant has isolated data and API keys
2. Use different Postman environments for different tenants
3. Monitor resource usage per tenant via analytics

## Troubleshooting

### Common Issues

#### 1. Authentication Errors
**Problem**: `401 Unauthorized` responses
**Solutions**:
- Verify JWT token is valid and not expired
- Check token format: `Authorization: Bearer <token>`
- Try refreshing token using `/api/v1/auth/refresh`

#### 2. Permission Errors
**Problem**: `403 Forbidden` responses
**Solutions**:
- Verify user has correct role (admin for sensitive operations)
- Check if you're accessing resources from the correct tenant
- Ensure you're authenticated with the right user

#### 3. API Key Issues
**Problem**: Registration fails with API key errors
**Solutions**:
- Verify `X-API-Key` header is set correctly
- Confirm API key belongs to an active tenant
- Check API key format (should be a valid UUID/string)

#### 4. Database Connection Issues
**Problem**: `500 Internal Server Error` or connection timeouts
**Solutions**:
- Ensure PostgreSQL and Redis are running
- Check database configuration in `config/database.yml`
- Verify environment variables are set correctly

#### 5. Event Processing Delays
**Problem**: Events not appearing immediately
**Solutions**:
- Events are processed asynchronously via Sidekiq
- Check Sidekiq dashboard for job status
- Monitor event status in the database

### Debug Tools

#### API Documentation
- Visit `http://localhost:3000/api-docs` for interactive documentation
- Test endpoints directly in the browser
- View request/response schemas

#### Sidekiq Dashboard
- Visit `http://localhost:3000/sidekiq` (requires authentication)
- Monitor background job processing
- View failed jobs and retry them

#### Rails Logs
```bash
# View application logs
tail -f log/development.log

# View Sidekiq logs
tail -f log/sidekiq.log
```

#### Database Inspection
```bash
# Open Rails console
rails console

# Check recent events
Event.last(5)

# Check user authentication
User.find_by(email: 'your.email@example.com')
```

## API Reference

### Response Format
All API responses follow this structure:
```json
{
  "success": true|false,
  "message": "Optional message",
  "data": { ... },
  "errors": ["Error messages"] // Only present on errors
}
```

### HTTP Status Codes
- `200 OK`: Successful request
- `201 Created`: Resource created successfully
- `400 Bad Request`: Invalid request data
- `401 Unauthorized`: Authentication required
- `403 Forbidden`: Insufficient permissions
- `404 Not Found`: Resource not found
- `422 Unprocessable Entity`: Validation errors
- `500 Internal Server Error`: Server error

### Pagination
List endpoints support pagination:
```
GET /api/v1/events?page=1&per_page=20
```

Response includes pagination metadata:
```json
{
  "data": [...],
  "pagination": {
    "current_page": 1,
    "total_pages": 5,
    "total_count": 100,
    "per_page": 20
  }
}
```

### Rate Limiting
- API requests are rate-limited to prevent abuse
- Check response headers for rate limit information:
  - `X-RateLimit-Limit`: Maximum requests per window
  - `X-RateLimit-Remaining`: Remaining requests
  - `X-RateLimit-Reset`: Time when limit resets

### Error Handling
Detailed error responses include:
```json
{
  "success": false,
  "errors": [
    "Email has already been taken",
    "Password is too short"
  ]
}
```

---

## Quick Start Checklist

- [ ] Import Postman collection
- [ ] Configure environment variables
- [ ] Get tenant API key
- [ ] Start Rails server and dependencies
- [ ] Test health check endpoint
- [ ] Register first user
- [ ] Create a project
- [ ] Ingest sample events
- [ ] Set up ledger accounts
- [ ] Record financial transactions
- [ ] Explore analytics

## Support

For additional help:
1. Check the API documentation at `/api-docs`
2. Review Rails logs for detailed error information
3. Monitor Sidekiq dashboard for background job status
4. Test individual endpoints using the Postman collection

**Version**: 1.0.0
**API Version**: v1
**Last Updated**: April 9, 2026</content>
<parameter name="filePath">/home/krish/my_api_app/API_USAGE_GUIDE.md