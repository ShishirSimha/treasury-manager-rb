module Transactions
  class BalanceCalculator
    def initialize(transaction)
      @transaction = transaction
    end

    def call
      ActiveRecord::Base.transaction do
        account = @transaction.account.lock!

        previous_balance = account.transactions.active.activation_ordered
          .where.not(id: @transaction.id).lock.last&.balance || account.opening_balance

        @transaction.balance = previous_balance + @transaction.debit - @transaction.credit
        @transaction.status = "ACTIVE"
        @transaction.activated_at = Time.current
        @transaction.save!
      end
    end
  end
end
