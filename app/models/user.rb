class User < ApplicationRecord
  ROLES = %w[maker checker admin auditor].freeze

  devise :database_authenticatable, :recoverable, :rememberable, :validatable

  belongs_to :organization
  has_many :created_accounts, class_name: "Account", foreign_key: :created_by_id, dependent: :restrict_with_error
  has_many :made_tasks, class_name: "Task", foreign_key: :maker_id, dependent: :restrict_with_error
  has_many :checked_tasks, class_name: "Task", foreign_key: :checker_id, dependent: :nullify
  has_many :audit_logs, foreign_key: :actor_id, dependent: :nullify, inverse_of: :actor

  validates :role, inclusion: { in: ROLES }

  def admin?
    role == "admin"
  end

  def maker?
    role == "maker"
  end

  def checker?
    role == "checker"
  end

  def auditor?
    role == "auditor"
  end

  def can_review_tasks?
    checker? || admin?
  end
end
