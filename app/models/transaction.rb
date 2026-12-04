class Transaction < ApplicationRecord
  include TwoDecimalMoney

  belongs_to :account
  belongs_to :payment, optional: true, inverse_of: :ledger_transaction
  has_many :tasks, as: :taskable, dependent: :destroy

  TYPES = %w[OPENING INFLOW OUTFLOW ADJUSTMENT].freeze
  STATUSES = %w[PENDING ACTIVE VOID REJECTED].freeze
  CATEGORIES = %w[BOOKING_RECEIPT REFUND COMMISSION SUPPLIER_PAYMENT FX_SETTLEMENT BANK_FEE TRANSFER ADJUSTMENT OTHER].freeze

  validates :transaction_date, presence: true
  validate  :transaction_date_not_in_future
  validates :transaction_type, inclusion: { in: TYPES }
  validates :category, inclusion: { in: CATEGORIES }
  validates :status, inclusion: { in: STATUSES }
  validates :currency, presence: true
  validates :reference_id, presence: true, uniqueness: true, length: { maximum: 100 }
  validates :debit, :credit, numericality: { greater_than_or_equal_to: 0 }
  validate  :exactly_one_of_debit_or_credit
  validate  :amount_matches_type
  validate  :debit_and_credit_have_at_most_two_decimal_places

  scope :active, -> { where(status: "ACTIVE") }
  scope :ordered, -> { order(:transaction_date, :id) }
  scope :activation_ordered, -> { order(:activated_at, :id) }

  def debit_money
    Money.from_amount(debit, currency)
  end

  def credit_money
    Money.from_amount(credit, currency)
  end

  def balance_money
    balance && Money.from_amount(balance, currency)
  end

  def active?
    status == "ACTIVE"
  end

  def task_approved!(_task)
    Transactions::BalanceCalculator.new(self).call
  end

  def task_rejected!(_task)
    update!(status: "REJECTED")
  end

  private

  def transaction_date_not_in_future
    return if transaction_date.blank?

    errors.add(:transaction_date, "cannot be in the future") if transaction_date > Date.current
  end

  def exactly_one_of_debit_or_credit
    return if transaction_type == "OPENING"

    debit_positive = debit.to_d.positive?
    credit_positive = credit.to_d.positive?
    return if debit_positive ^ credit_positive

    errors.add(:base, "exactly one of debit or credit must be positive")
  end

  def amount_matches_type
    case transaction_type
    when "INFLOW"
      errors.add(:debit, "must be greater than 0 for INFLOW") unless debit.to_d.positive?
    when "OUTFLOW"
      errors.add(:credit, "must be greater than 0 for OUTFLOW") unless credit.to_d.positive?
    end
  end

  def debit_and_credit_have_at_most_two_decimal_places
    errors.add(:debit, "can have at most 2 decimal places") if more_than_two_decimal_places?(debit)
    errors.add(:credit, "can have at most 2 decimal places") if more_than_two_decimal_places?(credit)
  end
end
