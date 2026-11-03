module Api
  module V1
    module Ledger
      class TransactionsController < BaseController
        before_action :set_transaction, only: [:show, :entries, :approve, :reject]

        # POST /api/v1/ledger/transactions
        # Create a new transaction with entries
        def create
          # Create transaction within a database transaction for consistency
          @transaction = nil
          
          ApplicationRecord.transaction do
            @transaction = current_tenant.ledger_transactions.build(transaction_params)
            
            # Add entries to the transaction
            params[:entries]&.each do |entry|
              account = current_tenant.accounts.find(entry[:account_id])
              @transaction.add_entry(
                account: account,
                debit_amount: entry[:debit_amount].to_f,
                credit_amount: entry[:credit_amount].to_f
              )
            end

            # Save and validate
            unless @transaction.save
              raise ActiveRecord::Rollback
            end

            # Validate the transaction is balanced before creating entries
            unless @transaction.balanced?
              @transaction.errors.add(:base, "Transaction must be balanced (debits == credits)")
              raise ActiveRecord::Rollback
            end

            # Save entries
            @transaction.entries.each(&:save!)
          end

          if @transaction.persisted?
            render json: @transaction, serializer: ::TransactionSerializer, status: :created
          else
            render json: {
              success: false,
              errors: @transaction.errors.full_messages
            }, status: :unprocessable_entity
          end
        rescue ActiveRecord::Rollback
          render json: {
            success: false,
            errors: @transaction&.errors&.full_messages || ["Transaction creation failed"]
          }, status: :unprocessable_entity
        end

        # GET /api/v1/ledger/transactions
        def index
          transactions = current_tenant.ledger_transactions.order(date: :desc)
          transactions = transactions.where(status: params[:status]) if params[:status].present?

          paginated(transactions, serializer: TransactionSerializer)
        end

        # GET /api/v1/ledger/transactions/:id
        def show
          render json: @transaction, serializer: ::TransactionSerializer, status: :ok
        end

        # GET /api/v1/ledger/transactions/:id/entries
        def entries
          entries = @transaction.entries.includes(:account)
          paginated(entries, serializer: EntrySerializer)
        end

        # POST /api/v1/ledger/transactions/:id/approve
        # Approve a transaction making it immutable
        def approve
          return forbidden unless current_user.admin?
          
          unless @transaction.can_modify?
            return render json: {
              success: false,
              error: "Cannot modify #{@transaction.status} transactions"
            }, status: :unprocessable_entity
          end

          begin
            @transaction.approve!
            render json: @transaction, serializer: ::TransactionSerializer, status: :ok
          rescue StandardError => e
            render json: {
              success: false,
              error: e.message
            }, status: :unprocessable_entity
          end
        end

        # POST /api/v1/ledger/transactions/:id/reject
        # Reject a transaction
        def reject
          return forbidden unless current_user.admin?

          unless @transaction.can_modify?
            return render json: {
              success: false,
              error: "Cannot modify #{@transaction.status} transactions"
            }, status: :unprocessable_entity
          end

          @transaction.reject!(params[:reason])
          render json: @transaction, serializer: ::TransactionSerializer, status: :ok
        end

        private

        def set_transaction
          @transaction = current_tenant.ledger_transactions.find(params[:id])
        end

        def transaction_params
          params.require(:transaction).permit(:date, :reference, :description)
        end
      end
    end
  end
end
