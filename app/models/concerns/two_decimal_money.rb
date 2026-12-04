module TwoDecimalMoney
  extend ActiveSupport::Concern

  private

  def more_than_two_decimal_places?(amount)
    amount.present? && (amount * 100).frac.nonzero?
  end
end
