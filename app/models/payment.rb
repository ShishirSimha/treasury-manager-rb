class Payment < ApplicationRecord
  include TwoDecimalMoney

  STATUSES = %w[PENDING APPROVED REJECTED].freeze

  belongs_to :organization
  belongs_to :account
  belongs_to :counterparty
  belongs_to :created_by, class_name: "User"
  has_many :tasks, as: :taskable, dependent: :destroy
  has_one :ledger_transaction, class_name: "Transaction", foreign_key: :payment_id, inverse_of: :payment, dependent: :restrict_with_error

  after_initialize :set_defaults, if: :new_record?

  validates :amount, numericality: { greater_than: 0 }
  validates :currency, :reference, :payment_date, presence: true
  validates :reference, length: { maximum: 100 }, uniqueness: { scope: :organization_id }
  validates :status, inclusion: { in: STATUSES }
  validate :amount_has_at_most_two_decimal_places
  validate :payment_date_not_in_future
  validate :payable_parties, on: :create

  def pending_task
    tasks.pending.order(:id).last
  end

  def amount_money
    Money.from_amount(amount, currency)
  end

  def task_approved!(_task)
    Payments::Poster.new(self).call
  end

  def task_rejected!(_task)
    update!(status: "REJECTED")
  end

  private

  def set_defaults
    self.status ||= "PENDING"
    self.currency ||= "INR"
  end

  def amount_has_at_most_two_decimal_places
    errors.add(:amount, "can have at most 2 decimal places") if more_than_two_decimal_places?(amount)
  end

  def payment_date_not_in_future
    return if payment_date.blank?

    errors.add(:payment_date, "cannot be in the future") if payment_date > Date.current
  end

  def payable_parties
    if account.present?
      errors.add(:account, "must be approved") unless account.status == "APPROVED"
      errors.add(:account, "must belong to the organization") if organization_id.present? && account.organization_id != organization_id
      errors.add(:currency, "must match the account") if currency.present? && currency != account.currency
    end

    return if counterparty.blank?

    errors.add(:counterparty, "must be approved") unless counterparty.status == "APPROVED"
    if organization_id.present? && counterparty.organization_id != organization_id
      errors.add(:counterparty, "must belong to the organization")
    end
    return if account.blank?

    errors.add(:counterparty, "currency must match the account") if counterparty.currency != account.currency
  end
end
