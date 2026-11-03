require 'rails_helper'

RSpec.describe 'Event Ingestion', type: :request do
  let(:user) { create(:user) }
  let(:tenant) { user.tenant }
  let(:headers) { authenticated_headers(user: user, tenant: tenant) }
  let(:project) { create(:project, tenant: tenant) }

  describe 'POST /api/v1/events/batch' do
    let(:events_payload) do
      {
        events: [
          {
            id: SecureRandom.uuid,
            type: 'user.created',
            data: { user_id: SecureRandom.uuid, email: 'user1@example.com' },
            metadata: { source: 'mobile' }
          },
          {
            id: SecureRandom.uuid,
            type: 'user.updated',
            data: { user_id: SecureRandom.uuid, email: 'user2@example.com' },
            metadata: { source: 'web' }
          },
          {
            id: SecureRandom.uuid,
            type: 'transaction.completed',
            data: { amount: 100.50, currency: 'USD' },
            metadata: { source: 'api' }
          }
        ]
      }
    end

    it 'ingests batch of events successfully' do
      expect {
        post '/api/v1/events/batch', 
             params: events_payload, 
             headers: headers, 
             as: :json
      }.to change(Event, :count).by(3)

      expect(response).to have_http_status(:accepted)
      json = JSON.parse(response.body)
      
      expect(json['success']).to be true
      expect(json['data']['count']).to eq(3)
      expect(json['data']['event_ids'].length).to eq(3)
    end

    it 'rejects empty event batch' do
      post '/api/v1/events/batch', 
           params: { events: [] }, 
           headers: headers, 
           as: :json

      expect(response).to have_http_status(:bad_request)
      json = JSON.parse(response.body)
      expect(json['success']).to be false
    end

    it 'rejects too many events (> 1000)' do
      large_batch = {
        events: Array.new(1001) do
          {
            id: SecureRandom.uuid,
            type: 'test.event',
            data: {}
          }
        end
      }

      post '/api/v1/events/batch', 
           params: large_batch, 
           headers: headers, 
           as: :json

      expect(response).to have_http_status(:bad_request)
    end

    it 'queues processing job' do
      expect(ProcessEventsJob).to receive(:perform_later).at_least(:once)
      
      post '/api/v1/events/batch', 
           params: events_payload, 
           headers: headers, 
           as: :json
    end
  end

  describe 'GET /api/v1/events' do
    before do
      create_list(:event, 5, tenant: tenant, status: 'pending')
      create_list(:event, 3, tenant: tenant, status: 'processed')
    end

    it 'lists all events for tenant' do
      get '/api/v1/events', headers: headers, as: :json

      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      
      expect(json['success']).to be true
      expect(json['data'].length).to eq(8)
    end

    it 'filters by type' do
      create_list(:event, 2, tenant: tenant, event_type: 'custom.event')
      
      get '/api/v1/events?type=custom.event', headers: headers, as: :json

      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      
      expect(json['data'].length).to eq(2)
      expect(json['data'].all? { |e| e['event_type'] == 'custom.event' }).to be true
    end

    it 'filters by status' do
      get '/api/v1/events?status=processed', headers: headers, as: :json

      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      
      expect(json['data'].length).to eq(3)
    end
  end

  describe 'Event processing' do
    it 'marks event as processed' do
      event = create(:event, tenant: tenant, status: 'pending')

      event.mark_processed!(result: { processed: true })
      
      expect(event.status).to eq('processed')
      expect(event.processed_at).not_to be_nil
      expect(event.processing_result['processed']).to be true
    end

    it 'marks event as failed with error' do
      event = create(:event, tenant: tenant, status: 'pending')
      error = StandardError.new('Test error')

      event.mark_failed!(error)
      
      expect(event.status).to eq('failed')
      expect(event.error_message).to include('Test error')
      expect(event.retry_count).to eq(1)
    end

    it 'allows retry of failed events' do
      event = create(:event, tenant: tenant, status: 'failed', retry_count: 1)

      expect(event.retryable?).to be true
      
      event.reset_for_retry!
      expect(event.status).to eq('pending')
      expect(event.error_message).to be_nil
    end

    it 'stops retrying after threshold exceeded' do
      event = create(:event, tenant: tenant, status: 'failed', retry_count: 3)

      expect(event.retryable?).to be false
    end
  end
end
