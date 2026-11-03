module Api
  module V1
    module Ledger
      class EntriesController < BaseController
        # GET /api/v1/ledger/entries
        def index
          entries = current_tenant.entries.includes(:account).order(created_at: :desc)
          
          if params[:account_id].present?
            entries = entries.where(account_id: params[:account_id])
          end

          paginated(entries, serializer: EntrySerializer)
        end

        # GET /api/v1/ledger/entries/:id
        def show
          entry = current_tenant.entries.find(params[:id])
          render json: entry, serializer: EntrySerializer, status: :ok
        end
      end
    end
  end
end
