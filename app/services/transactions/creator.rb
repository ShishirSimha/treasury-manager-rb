module Transactions
  class Creator
    def initialize(account:, maker:, attributes:)
      @account = account
      @maker = maker
      @attributes = attributes.to_h.symbolize_keys
    end

    def call
      txn = @account.transactions.build(@attributes)
      txn.status = "PENDING"
      txn.currency = @account.currency if txn.currency.blank?
      txn.debit = 0 if txn.debit.nil?
      txn.credit = 0 if txn.credit.nil?
      return txn unless txn.valid?

      ActiveRecord::Base.transaction do
        txn.save!
        txn.tasks.create!(maker: @maker, action: task_action(txn))
      end
      txn
    end

    private

    def task_action(txn)
      txn.transaction_type == "ADJUSTMENT" ? "ADJUSTMENT" : "CREATE"
    end
  end
end
