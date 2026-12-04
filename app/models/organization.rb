class Organization < ApplicationRecord
  has_many :users, dependent: :restrict_with_error
  has_many :accounts, dependent: :restrict_with_error
  has_many :counterparties, dependent: :restrict_with_error
  has_many :payments, dependent: :restrict_with_error
  has_many :audit_logs, dependent: :restrict_with_error

  validates :name, presence: true
end
