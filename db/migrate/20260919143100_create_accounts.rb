class CreateAccounts < ActiveRecord::Migration[8.1]
  def change
    create_table :accounts do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.string :account_type, null: false
      t.decimal :opening_balance, precision: 19, scale: 4, null: false, default: 0
      t.string :currency, null: false, default: "INR"
      t.string :status, null: false, default: "UNDER_REVIEW"

      t.timestamps
    end

    add_index :accounts, :status
    add_index :accounts, [ :user_id, :status ]
  end
end
