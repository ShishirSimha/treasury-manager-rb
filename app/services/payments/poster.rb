module Payments
  # Posts one ACTIVE outflow for an approved payment.
  # The payment task is the only task: the ledger row is not submitted for a second review.
  class Poster
    def initialize(payment)
      @payment = payment
    end

    def call
      raise ArgumentError, "only a pending payment can be posted" unless @payment.status == "PENDING"

      ActiveRecord::Base.transaction do
        account = Account.lock.find(@payment.account_id)
        ensure_still_payable!(account)

        txn = account.transactions.build(
          payment: @payment,
          transaction_date: @payment.payment_date,
          transaction_type: "OUTFLOW",
          category: "SUPPLIER_PAYMENT",
          description: @payment.description.presence || "Payment #{@payment.reference}",
          debit: 0,
          credit: @payment.amount,
          currency: account.currency,
          reference_id: "PAY-#{@payment.id}",
          status: "PENDING"
        )
        txn.save!
        Transactions::BalanceCalculator.new(txn).call
        @payment.update!(status: "APPROVED")
      end
      @payment
    end

    private

    def ensure_still_payable!(account)
      unless account.status == "APPROVED" && account.organization_id == @payment.organization_id
        @payment.errors.add(:account, "must be approved")
      end
      counterparty = @payment.counterparty
      unless counterparty.status == "APPROVED" && counterparty.organization_id == @payment.organization_id
        @payment.errors.add(:counterparty, "must be approved")
      end
      if counterparty.currency != account.currency || @payment.currency != account.currency
        @payment.errors.add(:currency, "must match the account")
      end
      raise ActiveRecord::RecordInvalid, @payment if @payment.errors.any?
    end
  end
end
