class CreateTransactions < ActiveRecord::Migration[8.1]
  def change
    create_table :transactions do |t|
      t.references :account, null: false, foreign_key: true
      t.date :transaction_date, null: false
      t.string :description
      t.string :transaction_type, null: false
      t.string :category, null: false
      t.decimal :debit, precision: 19, scale: 4, default: 0, null: false
      t.decimal :credit, precision: 19, scale: 4, default: 0, null: false
      t.decimal :balance, precision: 19, scale: 4
      t.string :currency, default: "INR", null: false
      t.string :reference_id, limit: 100, null: false
      t.string :status, null: false, default: "PENDING"
      t.datetime :activated_at

      t.timestamps
    end

    add_index :transactions, [ :account_id, :transaction_date ], name: "idx_transactions_account_date"
    add_index :transactions, :reference_id, unique: true, name: "idx_transactions_reference"
    add_index :transactions, [ :account_id, :status ], name: "idx_transactions_status"
    add_index :transactions, [ :account_id, :activated_at ], name: "idx_transactions_account_activated_at"
  end
end
