class Task < ApplicationRecord
  belongs_to :taskable, polymorphic: true
  belongs_to :maker, class_name: "User"
  belongs_to :checker, class_name: "User", optional: true

  STATUSES = %w[PENDING APPROVED REJECTED].freeze
  ACTIONS  = %w[CREATE DEACTIVATE ADJUSTMENT PAY CHANGE_BANK].freeze

  validates :status, inclusion: { in: STATUSES }
  validates :action, inclusion: { in: ACTIONS }
  validates :comment, presence: true, if: -> { status == "REJECTED" }
  validate :checker_must_differ_from_maker

  scope :pending, -> { where(status: "PENDING") }

  def approve!(by:)
    ActiveRecord::Base.transaction do
      update!(status: "APPROVED", checker: by)
      taskable.task_approved!(self)
    end
  end

  def reject!(by:, comment:)
    ActiveRecord::Base.transaction do
      update!(status: "REJECTED", checker: by, comment: comment)
      taskable.task_rejected!(self)
    end
  end

  def pending?
    status == "PENDING"
  end

  private

  def checker_must_differ_from_maker
    return if checker_id.blank?

    errors.add(:checker, "must differ from maker") if checker_id == maker_id
  end
end
