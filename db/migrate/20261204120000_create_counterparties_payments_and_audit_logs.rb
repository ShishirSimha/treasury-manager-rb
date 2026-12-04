class CreateCounterpartiesPaymentsAndAuditLogs < ActiveRecord::Migration[8.1]
  def change
    create_table :counterparties do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.string :kind, null: false
      t.string :name, null: false
      t.string :bank_name, null: false
      t.string :account_number, null: false
      t.string :ifsc, null: false
      t.string :currency, null: false, default: "INR"
      t.string :status, null: false, default: "UNDER_REVIEW"
      t.jsonb :pending_bank_details
      t.timestamps
    end
    add_index :counterparties, [ :organization_id, :status ]

    create_table :payments do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :account, null: false, foreign_key: true
      t.references :counterparty, null: false, foreign_key: true
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.decimal :amount, precision: 19, scale: 4, null: false
      t.string :currency, null: false, default: "INR"
      t.date :payment_date, null: false
      t.string :description
      t.string :reference, null: false
      t.string :status, null: false, default: "PENDING"
      t.timestamps
    end
    add_index :payments, [ :organization_id, :reference ], unique: true
    add_index :payments, [ :organization_id, :status ]

    add_reference :transactions, :payment, foreign_key: true, index: { unique: true }

    create_table :audit_logs do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :actor, foreign_key: { to_table: :users }
      t.string :action, null: false
      t.references :auditable, polymorphic: true, null: false
      t.jsonb :changeset, null: false, default: {}
      t.string :ip
      t.datetime :created_at, null: false
    end
    add_index :audit_logs, [ :organization_id, :created_at ]
  end
end
