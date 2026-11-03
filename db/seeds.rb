# ==================== Database Seeding ====================
# This file populates the database with sample data for development and testing
# Run with: rails db:seed

require 'faker'

# Clear existing data (development only!)
if Rails.env.development?
  [AnalyticsEvent, Entry, Event, Ledger::Transaction, Account, Project, ApiToken, User, Tenant].each(&:delete_all)
end

puts "Seeding database..."

# ==================== Create Tenants ====================
puts "Creating tenants..."

tenant1 = Tenant.create!(
  name: "Acme Corporation",
  slug: "acme-corp",
  status: "active",
  description: "Leading technology company",
  metadata: { plan_tier: "enterprise", max_users: 100, max_projects: 50 }
)

tenant2 = Tenant.create!(
  name: "StartupXYZ",
  slug: "startupxyz",
  status: "active",
  description: "Fast-growing SaaS startup",
  metadata: { plan_tier: "pro", max_users: 25, max_projects: 10 }
)

puts "✓ Created #{Tenant.count} tenants"

# ==================== Create Users ====================
puts "Creating users..."

admin1 = User.create!(
  tenant: tenant1,
  email: "admin@acme.com",
  password: "SecurePassword123!",
  password_confirmation: "SecurePassword123!",
  first_name: "Alice",
  last_name: "Admin",
  role: "admin",
  status: "active"
)

member1 = User.create!(
  tenant: tenant1,
  email: "member@acme.com",
  password: "SecurePassword123!",
  password_confirmation: "SecurePassword123!",
  first_name: "Bob",
  last_name: "Member",
  role: "member",
  status: "active"
)

viewer1 = User.create!(
  tenant: tenant1,
  email: "viewer@acme.com",
  password: "SecurePassword123!",
  password_confirmation: "SecurePassword123!",
  first_name: "Charlie",
  last_name: "Viewer",
  role: "viewer",
  status: "active"
)

admin2 = User.create!(
  tenant: tenant2,
  email: "admin@startup.com",
  password: "SecurePassword123!",
  password_confirmation: "SecurePassword123!",
  first_name: "Diana",
  last_name: "Founder",
  role: "admin",
  status: "active"
)

puts "✓ Created #{User.count} users"

# ==================== Create API Tokens ====================
puts "Creating API tokens..."

admin1.create_api_token(name: "Dev API Key", expires_in: 1.year)
admin2.create_api_token(name: "Production Key", expires_in: nil)

puts "✓ Created #{ApiToken.count} API tokens"

# ==================== Create Projects ====================
puts "Creating projects..."

project1 = Project.create!(
  tenant: tenant1,
  name: "Website Analytics",
  slug: "analytics",
  description: "Master data analytics platform",
  status: "active"
)

project2 = Project.create!(
  tenant: tenant1,
  name: "Mobile App Events",
  slug: "mobile-events",
  description: "Mobile application event tracking",
  status: "active"
)

project3 = Project.create!(
  tenant: tenant2,
  name: "Customer Insights",
  slug: "customer-insights",
  description: "Real-time customer behavior analysis",
  status: "active"
)

puts "✓ Created #{Project.count} projects"

# ==================== Create Ledger Accounts ====================
puts "Creating ledger accounts..."

# Standard Chart of Accounts
accounts = {
  assets: [
    { number: "1000", name: "Cash", description: "Cash accounts" },
    { number: "1100", name: "Accounts Receivable", description: "Customer receivables" },
    { number: "1200", name: "Inventory", description: "Product inventory" }
  ],
  liabilities: [
    { number: "2000", name: "Accounts Payable", description: "Vendor payables" },
    { number: "2100", name: "Short-term Debt", description: "Short-term loans" }
  ],
  equity: [
    { number: "3000", name: "Common Stock", description: "Issued Common Stock" },
    { number: "3100", name: "Retained Earnings", description: "Retained earnings" }
  ],
  revenue: [
    { number: "4000", name: "Product Sales", description: "Revenue from product sales" },
    { number: "4100", name: "Service Revenue", description: "Revenue from services" }
  ],
  expense: [
    { number: "5000", name: "Cost of Goods Sold", description: "Direct product costs" },
    { number: "5100", name: "Salaries and Wages", description: "Employee compensation" },
    { number: "5200", name: "Operating Expenses", description: "General operating costs" }
  ]
}

accounts.each do |type, account_list|
  account_list.each do |acc|
    Account.create!(
      tenant: tenant1,
      number: acc[:number],
      name: acc[:name],
      description: acc[:description],
      account_type: type.to_s.singularize,
      status: "active"
    )
  end
end

puts "✓ Created #{Account.count} ledger accounts"

# ==================== Create Sample Transactions ====================
puts "Creating sample transactions..."

# Get accounts for transactions
cash_account = Account.find_by(number: "1000", tenant: tenant1)
receivable_account = Account.find_by(number: "1100", tenant: tenant1)
sales_account = Account.find_by(number: "4000", tenant: tenant1)
payable_account = Account.find_by(number: "2000", tenant: tenant1)

# Transaction 1: Sales transaction
txn1 = Ledger::Transaction.create!(
  tenant: tenant1,
  date: Date.today,
  reference: "SAL-001",
  description: "Product sales revenue",
  status: "draft"
)
txn1.add_entry(account: receivable_account, debit_amount: 10000, credit_amount: 0)
txn1.add_entry(account: sales_account, debit_amount: 0, credit_amount: 10000)
txn1.entries.each(&:save!)
txn1.approve!

# Transaction 2: Cash collection
txn2 = Ledger::Transaction.create!(
  tenant: tenant1,
  date: Date.today - 2.days,
  reference: "COL-001",
  description: "Collection from customer",
  status: "draft"
)
txn2.add_entry(account: cash_account, debit_amount: 5000, credit_amount: 0)
txn2.add_entry(account: receivable_account, debit_amount: 0, credit_amount: 5000)
txn2.entries.each(&:save!)
txn2.approve!

puts "✓ Created #{Ledger::Transaction.where(tenant: tenant1).count} transactions"

# ==================== Create Events ====================
puts "Creating events..."

event_types = [
  { type: 'user.created', data: -> { { user_id: SecureRandom.uuid, email: Faker::Internet.email } } },
  { type: 'user.updated', data: -> { { user_id: SecureRandom.uuid, updated_field: 'profile' } } },
  { type: 'transaction.created', data: -> { { amount: rand(100..10000), currency: 'USD' } } },
  { type: 'transaction.completed', data: -> { { transaction_id: SecureRandom.uuid, status: 'success' } } },
  { type: 'payment.processed', data: -> { { payment_id: SecureRandom.uuid, amount: rand(50..5000) } } }
]

# Create events for tenant1
50.times do
  event_def = event_types.sample
  Event.create!(
    tenant: tenant1,
    project: [project1, project2].sample,
    event_type: event_def[:type],
    payload: event_def[:data].call,
    metadata: { source: ['api', 'web', 'mobile'].sample },
    status: ['pending', 'processed'].sample
  )
end

# Create events for tenant2
30.times do
  event_def = event_types.sample
  Event.create!(
    tenant: tenant2,
    project: project3,
    event_type: event_def[:type],
    payload: event_def[:data].call,
    metadata: { source: ['api', 'mobile'].sample },
    status: ['pending', 'processed'].sample
  )
end

puts "✓ Created #{Event.count} events"

# ==================== Create Analytics Events ====================
puts "Creating analytics aggregates..."

# Create hourly analytics summaries
12.times do |i|
  timestamp = Time.current - (i * 60).minutes
  
  AnalyticsEvent.create!(
    tenant: tenant1,
    event_type: 'user.created',
    user_id: SecureRandom.uuid,
    metadata: { source: 'api' },
    recorded_at: timestamp
  )
  
  AnalyticsEvent.create!(
    tenant: tenant1,
    event_type: 'transaction.completed',
    metadata: { amount: rand(100..1000), count: rand(1..10) },
    recorded_at: timestamp
  )
end

puts "✓ Created #{AnalyticsEvent.count} analytics events"

# ==================== Seed Complete ====================
puts "\n" + "="*50
puts "✓ Database seeding completed successfully!"
puts "="*50
puts "\nCreated:"
puts "  - Tenants: #{Tenant.count}"
puts "  - Users: #{User.count}"
puts "  - Projects: #{Project.count}"
puts "  - Accounts: #{Account.count}"
puts "  - Transactions: #{Ledger::Transaction.count}"
puts "  - Events: #{Event.count}"
puts "  - Analytics Events: #{AnalyticsEvent.count}"
puts "\nDevelopment credentials:"
puts "  - Email: admin@acme.com"
puts "  - Password: SecurePassword123!"
puts "\nVisit http://localhost:3000/api-docs for API documentation"
