module Transactions
  class Adjuster
    def initialize(account:, maker:, target_balance:, description:)
      @account = account
      @maker = maker
      @target_balance = target_balance
      @description = description
    end

    def call
      current = @account.current_balance.amount
      target = Money.from_amount(BigDecimal(@target_balance.to_s), @account.currency).amount
      delta = target - current
      raise ArgumentError, "nothing to adjust" if delta.zero?

      Creator.new(
        account: @account,
        maker: @maker,
        attributes: {
          transaction_date: Date.current,
          transaction_type: "ADJUSTMENT",
          category: "ADJUSTMENT",
          description: @description.presence || "Balance adjustment",
          debit: delta.positive? ? delta.abs : 0,
          credit: delta.negative? ? delta.abs : 0,
          currency: @account.currency,
          reference_id: "ADJ-#{@account.id}-#{SecureRandom.hex(8)}"
        }
      ).call
    end
  end
end
