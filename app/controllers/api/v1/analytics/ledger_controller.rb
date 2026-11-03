module Api
  module V1
    module Analytics
      class LedgerController < BaseController
        # GET /api/v1/analytics/ledger/summary
        def summary
          accounts = current_tenant.accounts
          
          summary_data = {
            total_accounts: accounts.count,
            account_balances: accounts.includes(:entries).map { |acc|
              {
                id: acc.id,
                number: acc.number,
                name: acc.name,
                type: acc.account_type,
                balance: acc.balance
              }
            },
            transaction_count: current_tenant.ledger_transactions.count,
            approved_transactions: current_tenant.ledger_transactions.approved.count,
            pending_transactions: current_tenant.ledger_transactions.pending.count,
            last_transaction_date: current_tenant.ledger_transactions.order(date: :desc).first&.date
          }

          render json: {
            success: true,
            data: summary_data
          }, status: :ok
        end
      end
    end
  end
end
