module Transactions
  class Voider
    def initialize(transaction)
      @transaction = transaction
    end

    def call
      ActiveRecord::Base.transaction do
        account = @transaction.account.lock!
        txn = account.transactions.lock.find(@transaction.id)

        txn.update!(status: "VOID")

        subsequent = account.transactions.active.activation_ordered
          .where(
            "activated_at > :at OR (activated_at = :at AND id > :id)",
            at: txn.activated_at, id: txn.id
          ).lock.to_a

        previous_balance = account.transactions.active.activation_ordered
          .where(
            "activated_at < :at OR (activated_at = :at AND id < :id)",
            at: txn.activated_at, id: txn.id
          ).lock.last&.balance || account.opening_balance

        subsequent.each do |follower|
          follower.balance = previous_balance + follower.debit - follower.credit
          follower.save!
          previous_balance = follower.balance
        end
      end
    end
  end
end
