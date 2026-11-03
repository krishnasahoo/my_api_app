require 'rails_helper'

RSpec.describe 'Ledger Transactions', type: :request do
  let(:user) { create(:user, role: 'admin') }
  let(:tenant) { user.tenant }
  let(:headers) { authenticated_headers(user: user, tenant: tenant) }
  let(:asset_account) { create(:account, tenant: tenant, account_type: 'asset', number: '1000') }
  let(:liability_account) { create(:account, tenant: tenant, account_type: 'liability', number: '2000') }

  describe 'POST /api/v1/ledger/transactions' do
    let(:valid_params) do
      {
        transaction: {
          date: Date.today,
          reference: 'TXN-001',
          description: 'Test transaction',
          entries: [
            { account_id: asset_account.id, debit_amount: 1000, credit_amount: 0 },
            { account_id: liability_account.id, debit_amount: 0, credit_amount: 1000 }
          ]
        }
      }
    end

    it 'creates a balanced transaction successfully' do
      post '/api/v1/ledger/transactions', 
           params: valid_params, 
           headers: headers, 
           as: :json

      expect(response).to have_http_status(:created)
      json = JSON.parse(response.body)
      
      expect(json['success']).to be true
      transaction = json['data']
      expect(transaction['total_debits']).to eq(1000)
      expect(transaction['total_credits']).to eq(1000)
      expect(transaction['status']).to eq('draft')
    end

    it 'rejects unbalanced transactions' do
      params = valid_params
      params[:transaction][:entries][0][:debit_amount] = 1001  # Unbalanced

      post '/api/v1/ledger/transactions', 
           params: params, 
           headers: headers, 
           as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      json = JSON.parse(response.body)
      expect(json['success']).to be false
      expect(json['errors']).to include(match(/balanced/i))
    end
  end

  describe 'GET /api/v1/ledger/transactions' do
    before do
      create_list(:ledger_transaction, 3, tenant: tenant, status: 'draft')
      create_list(:ledger_transaction, 2, tenant: tenant, status: 'approved')
    end

    it 'lists all transactions' do
      get '/api/v1/ledger/transactions', headers: headers, as: :json

      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      
      expect(json['success']).to be true
      expect(json['data'].count).to eq(5)
    end

    it 'filters by status' do
      get '/api/v1/ledger/transactions?status=approved', headers: headers, as: :json

      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      
      expect(json['data'].count).to eq(2)
      expect(json['data'].all? { |t| t['status'] == 'approved' }).to be true
    end
  end

  describe 'POST /api/v1/ledger/transactions/:id/approve' do
    let(:transaction) do
      t = create(:ledger_transaction, tenant: tenant, status: 'draft')
      create(:entry, tenant: tenant, ledger_transaction: t, account: asset_account, debit_amount: 100, credit_amount: 0)
      create(:entry, tenant: tenant, ledger_transaction: t, account: liability_account, debit_amount: 0, credit_amount: 100)
      t
    end

    it 'approves a draft transaction' do
      post "/api/v1/ledger/transactions/#{transaction.id}/approve", 
           headers: headers, 
           as: :json

      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      
      expect(json['data']['status']).to eq('approved')
      expect(transaction.reload.status).to eq('approved')
    end
  end

  describe 'Account balances' do
    it 'calculates correct balance from entries' do
      create(:entry, tenant: tenant, account: asset_account, debit_amount: 1000, credit_amount: 0)
      create(:entry, tenant: tenant, account: asset_account, debit_amount: 500, credit_amount: 0)
      create(:entry, tenant: tenant, account: asset_account, debit_amount: 0, credit_amount: 200)

      get "/api/v1/ledger/accounts/#{asset_account.id}/balance", 
          headers: headers, 
          as: :json

      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      
      # Assets: debits increase balance, credits decrease balance
      # 1000 + 500 - 200 = 1300
      expect(json['data']['balance']).to eq(1300)
    end
  end
end
