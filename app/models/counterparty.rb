class Counterparty < ApplicationRecord
  BANK_FIELDS = %w[bank_name account_number ifsc currency].freeze
  KINDS = %w[customer supplier other].freeze
  STATUSES = %w[UNDER_REVIEW APPROVED REJECTED PENDING_BANK_CHANGE].freeze
  IFSC_FORMAT = /\A[A-Z]{4}0[A-Z0-9]{6}\z/

  belongs_to :organization
  belongs_to :created_by, class_name: "User"
  has_many :tasks, as: :taskable, dependent: :destroy
  has_many :payments, dependent: :restrict_with_error

  attr_accessor :bank_input

  after_initialize :set_defaults, if: :new_record?
  before_validation :normalize_live_bank_fields

  validates :name, :bank_name, :account_number, :ifsc, :currency, presence: true
  validates :kind, inclusion: { in: KINDS }
  validates :status, inclusion: { in: STATUSES }
  validates :ifsc, format: { with: IFSC_FORMAT, message: "is not a valid IFSC" }

  def pending_task
    tasks.pending.order(:id).last
  end

  def bank_details_locked?
    status.in?(%w[APPROVED PENDING_BANK_CHANGE])
  end

  def bank_field(name)
    source = bank_input.presence || effective_bank_details
    source[name.to_s]
  end

  def effective_bank_details
    source = pending_bank_details.presence || attributes.slice(*BANK_FIELDS)
    normalized_bank(source)
  end

  def bank_change?(bank)
    effective_bank_details != normalized_bank(bank)
  end

  def normalized_bank(bank)
    data = bank.to_h.stringify_keys
    {
      "bank_name" => data["bank_name"].to_s.strip,
      "account_number" => data["account_number"].to_s.strip,
      "ifsc" => data["ifsc"].to_s.strip.upcase,
      "currency" => data["currency"].to_s.strip.upcase
    }
  end

  # Profile fields save immediately. Bank fields on an approved counterparty are staged.
  def apply_edit!(by:, profile:, bank:)
    self.bank_input = normalized_bank(bank)
    profile = profile.to_h.stringify_keys.slice("name", "kind")

    if bank_details_locked?
      assign_attributes(profile)
      profile_valid = valid?
      add_bank_errors(bank_input) if bank_change?(bank_input)
      return false unless profile_valid && errors.empty?

      transaction do
        save!
        stage_bank_change!(by:, details: bank_input) if bank_change?(bank_input)
      end
      true
    else
      update(profile.merge(bank_input))
    end
  end

  def task_approved!(task)
    case task.action
    when "CREATE"
      update!(status: "APPROVED")
    when "CHANGE_BANK"
      apply_pending_bank_details!(task)
    end
  end

  def task_rejected!(task)
    case task.action
    when "CREATE"
      update!(status: "REJECTED")
    when "CHANGE_BANK"
      update!(pending_bank_details: nil, status: "APPROVED")
    end
  end

  private

  def set_defaults
    self.status ||= "UNDER_REVIEW"
    self.currency ||= "INR"
    self.kind ||= "supplier"
  end

  def normalize_live_bank_fields
    self.ifsc = ifsc.to_s.strip.upcase if ifsc.present?
    self.currency = currency.to_s.strip.upcase if currency.present?
  end

  def add_bank_errors(details)
    errors.add(:bank_name, "can't be blank") if details["bank_name"].blank?
    errors.add(:account_number, "can't be blank") if details["account_number"].blank?
    errors.add(:currency, "can't be blank") if details["currency"].blank?
    errors.add(:ifsc, "is not a valid IFSC") unless details["ifsc"].match?(IFSC_FORMAT)
  end

  def stage_bank_change!(by:, details:)
    details = normalized_bank(details)
    add_bank_errors(details)
    raise ActiveRecord::RecordInvalid, self if errors.any?

    update!(pending_bank_details: details, status: "PENDING_BANK_CHANGE")
    return if tasks.pending.exists?(action: "CHANGE_BANK")

    tasks.create!(maker: by, action: "CHANGE_BANK")
  end

  def apply_pending_bank_details!(task)
    details = normalized_bank(pending_bank_details)
    previous = normalized_bank(attributes.slice(*BANK_FIELDS))
    update!(
      bank_name: details["bank_name"],
      account_number: details["account_number"],
      ifsc: details["ifsc"],
      currency: details["currency"],
      pending_bank_details: nil,
      status: "APPROVED"
    )
    AuditLog.record!(
      organization: organization,
      actor: task.checker,
      action: "counterparty.change_bank_applied",
      auditable: self,
      changeset: { "before" => previous, "after" => details }
    )
  end
end
