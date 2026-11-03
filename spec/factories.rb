FactoryBot.define do
  factory :tenant do
    name { Faker::Company.name }
    slug { name.downcase.gsub(/\s+/, '-') }
    status { 'active' }
    api_key { SecureRandom.hex(32) }
    description { Faker::Lorem.paragraph }
  end

  factory :user do
    tenant
    email { Faker::Internet.email }
    first_name { Faker::Name.first_name }
    last_name { Faker::Name.last_name }
    password { Faker::Internet.password(min_length: 10) }
    password_confirmation { password }
    role { 'member' }
    status { 'active' }
  end

  factory :api_token do
    user
    name { "API Key #{Faker::Lorem.word.capitalize}" }
    token { SecureRandom.hex(32) }
  end

  factory :project do
    tenant
    name { Faker::App.name }
    slug { name.downcase.gsub(/\s+/, '-') }
    description { Faker::Lorem.paragraph }
    status { 'active' }
  end

  factory :account do
    tenant
    number { Faker::Number.hexadecimal(digits: 8) }
    name { Faker::Commerce.department }
    description { Faker::Lorem.sentence }
    account_type { 'asset' }
    status { 'active' }
  end

  factory :event do
    tenant
    project
    event_id { SecureRandom.uuid }
    event_type { 'user.created' }
    payload { { user_id: SecureRandom.uuid, email: Faker::Internet.email } }
    metadata { { source: 'api' } }
    status { 'pending' }
  end

  factory :ledger_transaction, class: 'Ledger::Transaction' do
    tenant
    date { Date.today }
    reference { "TXN-#{SecureRandom.hex(4).upcase}" }
    description { Faker::Lorem.sentence }
    status { 'draft' }
  end

  factory :entry do
    ledger_transaction { association :ledger_transaction }
    account { association :account, tenant: ledger_transaction.tenant }
    debit_amount { 0 }
    credit_amount { Faker::Number.decimal(l_digits: 4, r_digits: 2) }
  end

  factory :analytics_event do
    tenant
    event_type { 'user.created' }
    user_id { nil }
    metadata { { source: 'api' } }
    recorded_at { Time.current }
  end
end
