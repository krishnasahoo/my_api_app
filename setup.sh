#!/bin/bash

# Multi-Tenant SaaS API - Quick Setup Script
# This script helps you get the API running quickly

set -e

echo "🚀 Multi-Tenant SaaS API - Quick Setup"
echo "======================================"

# Check if Ruby is installed
if ! command -v ruby &> /dev/null; then
    echo "❌ Ruby is not installed. Please install Ruby 3.2+ first."
    exit 1
fi

# Check if Rails is installed
if ! command -v rails &> /dev/null; then
    echo "❌ Rails is not installed. Please install Rails 7.2+ first."
    exit 1
fi

# Check if PostgreSQL is running
if ! pg_isready &> /dev/null; then
    echo "⚠️  PostgreSQL doesn't seem to be running. Please start PostgreSQL first."
    echo "   On Ubuntu/Debian: sudo service postgresql start"
    echo "   On macOS: brew services start postgresql"
    exit 1
fi

# Check if Redis is running
if ! redis-cli ping &> /dev/null; then
    echo "⚠️  Redis doesn't seem to be running. Please start Redis first."
    echo "   On Ubuntu/Debian: sudo service redis-server start"
    echo "   On macOS: brew services start redis"
    exit 1
fi

echo "✅ Prerequisites check passed"

# Install dependencies
echo "📦 Installing Ruby dependencies..."
bundle install

# Setup database
echo "🗄️  Setting up database..."
rails db:create
rails db:migrate

# Generate JWT secret if not set
if [ -z "$JWT_SECRET_KEY" ]; then
    echo "🔐 Generating JWT secret key..."
    JWT_SECRET=$(rails secret)
    echo "JWT_SECRET_KEY=$JWT_SECRET" >> .env
    echo "✅ JWT secret added to .env file"
fi

# Create default tenant and API key
echo "🏢 Creating default tenant..."
rails runner "
tenant = Tenant.create!(
  name: 'Default Company',
  slug: 'default-company',
  status: 'active',
  description: 'Default tenant for development'
)
puts \"✅ Default tenant created with API key: #{tenant.api_key}\"
puts \"   Save this API key for user registration!\"
"

echo ""
echo "🎉 Setup complete!"
echo "=================="
echo ""
echo "To start the API server:"
echo "  rails server"
echo ""
echo "To start background jobs (in another terminal):"
echo "  bundle exec sidekiq"
echo ""
echo "API Documentation:"
echo "  http://localhost:3000/api-docs"
echo ""
echo "Sidekiq Dashboard:"
echo "  http://localhost:3000/sidekiq"
echo ""
echo "Next steps:"
echo "1. Import the Postman collection: MultiTenant_SaaS_API.postman_collection.json"
echo "2. Set your API key in Postman environment variables"
echo "3. Register your first user using the authentication endpoints"
echo "4. Follow the step-by-step guide in API_USAGE_GUIDE.md"
echo ""
echo "Happy coding! 🎊"</content>
<parameter name="filePath">/home/krish/my_api_app/setup.sh