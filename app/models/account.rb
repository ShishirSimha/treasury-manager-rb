class Account < ApplicationRecord
  include TwoDecimalMoney

  belongs_to :organization
  belongs_to :created_by, class_name: "User"
  has_many :tasks, as: :taskable, dependent: :destroy
  has_many :transactions, dependent: :destroy
  has_many :payments, dependent: :restrict_with_error

  ACCOUNT_TYPES = %w[checking savings credit money_market].freeze
  STATUSES = %w[UNDER_REVIEW APPROVED REJECTED PENDING_DEACTIVATION DEACTIVATED].freeze

  after_initialize :set_default_status, if: :new_record?

  validates :name, presence: true
  validates :account_type, inclusion: { in: ACCOUNT_TYPES }
  validates :status, inclusion: { in: STATUSES }
  validates :currency, presence: true
  validates :opening_balance, numericality: true
  validate :opening_balance_has_at_most_two_decimal_places

  def opening_balance_money
    Money.from_amount(opening_balance, currency)
  end

  def current_balance
    transactions.active.activation_ordered.last&.balance_money || opening_balance_money
  end

  def request_deactivation!(by:)
    raise ArgumentError, "only an approved account can be deactivated" unless status == "APPROVED"

    transaction do
      update!(status: "PENDING_DEACTIVATION")
      tasks.create!(maker: by, action: "DEACTIVATE")
    end
  end

  def task_approved!(task)
    case task.action
    when "CREATE"     then update!(status: "APPROVED"); create_opening_transaction!
    when "DEACTIVATE" then update!(status: "DEACTIVATED")
    end
  end

  def task_rejected!(task)
    case task.action
    when "CREATE"     then update!(status: "REJECTED")
    when "DEACTIVATE" then update!(status: "APPROVED")
    end
  end

  def approved?
    status == "APPROVED"
  end

  def pending_task
    tasks.pending.order(:id).last
  end

  private

  def set_default_status
    self.status ||= "UNDER_REVIEW"
  end

  def opening_balance_has_at_most_two_decimal_places
    errors.add(:opening_balance, "can have at most 2 decimal places") if more_than_two_decimal_places?(opening_balance)
  end

  def create_opening_transaction!
    transactions.create!(
      transaction_date: Date.current, transaction_type: "OPENING", category: "OTHER",
      description: "Opening balance",
      debit: opening_balance.negative? ? 0 : opening_balance,
      credit: opening_balance.negative? ? opening_balance.abs : 0,
      balance: opening_balance, currency: currency, reference_id: "OPENING-#{id}",
      status: "ACTIVE", activated_at: Time.current
    )
  end
end
