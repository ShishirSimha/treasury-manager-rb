class AuditLog < ApplicationRecord
  self.record_timestamps = false

  belongs_to :organization
  belongs_to :actor, class_name: "User", optional: true
  belongs_to :auditable, polymorphic: true

  validates :action, presence: true
  validates :created_at, presence: true

  def self.record!(organization:, action:, auditable:, actor: nil, changeset: {}, ip: nil)
    create!(
      organization: organization,
      actor: actor,
      action: action,
      auditable: auditable,
      changeset: changeset.presence || {},
      ip: ip.presence,
      created_at: Time.current
    )
  end
end
