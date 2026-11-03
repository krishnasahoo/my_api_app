module Api
  module V1
    module Ledger
      class AccountsController < BaseController
        before_action :set_account, only: [:show, :balance, :transactions]

        # GET /api/v1/ledger/accounts
        def index
          accounts = current_tenant.accounts.order(:number)
          accounts = accounts.by_type(params[:type]) if params[:type].present?

          paginated(accounts, serializer: AccountSerializer)
        end

        # POST /api/v1/ledger/accounts
        def create
          return forbidden unless current_user.admin?

          @account = current_tenant.accounts.build(account_params)

          if @account.save
            render json: @account, serializer: ::AccountSerializer, status: :created
          else
            render json: {
              success: false,
              errors: @account.errors.full_messages
            }, status: :unprocessable_entity
          end
        end

        # GET /api/v1/ledger/accounts/:id
        def show
          render json: @account, serializer: ::AccountSerializer, status: :ok
        end

        # GET /api/v1/ledger/accounts/:id/balance
        def balance
          render json: {
            success: true,
            data: {
              account_id: @account.id,
              number: @account.number,
              name: @account.name,
              balance: @account.balance,
              currency: 'USD'
            }
          }, status: :ok
        end

        # GET /api/v1/ledger/accounts/:id/transactions
        def transactions
          entries = @account.entries.includes(:account).order(created_at: :desc)
          paginated(entries, serializer: EntrySerializer)
        end

        private

        def set_account
          @account = current_tenant.accounts.find(params[:id])
        end

        def account_params
          permitted = [:number, :name, :description, :account_type, :status]

          if params[:account].present?
            params.require(:account).permit(*permitted)
          else
            params.permit(*permitted)
          end
        end
      end
    end
  end
end
