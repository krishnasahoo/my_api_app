require 'rails_helper'

RSpec.describe 'Authentication', type: :request do
  describe 'POST /api/v1/auth/register' do
    let(:user_params) do
      {
        email: 'newuser@example.com',
        password: 'SecurePassword123!',
        first_name: 'John',
        last_name: 'Doe'
      }
    end

    it 'registers a new user successfully' do
      post '/api/v1/auth/register', params: { user: user_params }, as: :json

      expect(response).to have_http_status(:created)
      json = JSON.parse(response.body)
      
      expect(json['success']).to be true
      expect(json['data']['user']['email']).to eq('newuser@example.com')
      expect(json['data']['token']).to be_present
    end

    it 'returns error with invalid email' do
      post '/api/v1/auth/register', 
           params: { user: user_params.merge(email: 'invalid-email') }, 
           as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      json = JSON.parse(response.body)
      expect(json['success']).to be false
    end
  end

  describe 'POST /api/v1/auth/login' do
    let(:user) { create(:user) }

    it 'logs in user with valid credentials' do
      post '/api/v1/auth/login', 
           params: {
             email: user.email,
             password: user.password,
             tenant_id: user.tenant_id
           }, 
           as: :json

      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      expect(json['success']).to be true
      expect(json['data']['token']).to be_present
    end

    it 'returns error with invalid password' do
      post '/api/v1/auth/login', 
           params: {
             email: user.email,
             password: 'wrongpassword',
             tenant_id: user.tenant_id
           }, 
           as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'POST /api/v1/auth/refresh' do
    let(:user) { create(:user) }
    let(:token) { JwtConfig.encode(user_id: user.id, tenant_id: user.tenant_id, email: user.email, role: user.role) }

    it 'refreshes token successfully' do
      post '/api/v1/auth/refresh', 
           headers: { 'Authorization' => "Bearer #{token}" }, 
           as: :json

      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      expect(json['data']['token']).to be_present
    end
  end
end
