class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_many :accounts, dependent: :restrict_with_error
  has_many :made_tasks, class_name: "Task", foreign_key: :maker_id, dependent: :restrict_with_error
  has_many :checked_tasks, class_name: "Task", foreign_key: :checker_id, dependent: :nullify
end
