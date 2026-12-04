class CreateOrganizationsAndRoles < ActiveRecord::Migration[8.1]
  def up
    create_table :organizations do |t|
      t.string :name, null: false
      t.timestamps
    end

    add_reference :users, :organization, foreign_key: true
    add_column :users, :role, :string, null: false, default: "maker"

    org_id = select_value("SELECT id FROM organizations LIMIT 1")
    unless org_id
      now = quote(Time.current)
      execute "INSERT INTO organizations (name, created_at, updated_at) VALUES ('Default Company', #{now}, #{now})"
      org_id = select_value("SELECT id FROM organizations ORDER BY id DESC LIMIT 1")
    end

    execute(<<~SQL.squish)
      UPDATE users
      SET organization_id = #{org_id},
          role = CASE WHEN admin THEN 'admin' ELSE 'maker' END
    SQL

    change_column_null :users, :organization_id, false
    add_index :users, :role

    add_reference :accounts, :organization, foreign_key: true
    add_reference :accounts, :created_by, foreign_key: { to_table: :users }

    execute(<<~SQL.squish)
      UPDATE accounts
      SET organization_id = #{org_id}, created_by_id = user_id
    SQL

    change_column_null :accounts, :organization_id, false
    change_column_null :accounts, :created_by_id, false

    if index_exists?(:accounts, :user_id)
      remove_index :accounts, :user_id
    end
    if index_exists?(:accounts, name: "index_accounts_on_user_id_and_status")
      remove_index :accounts, name: "index_accounts_on_user_id_and_status"
    end
    remove_foreign_key :accounts, :users
    remove_column :accounts, :user_id
    add_index :accounts, [ :organization_id, :status ]

    remove_column :users, :admin
  end

  def down
    add_column :users, :admin, :boolean, null: false, default: false
    execute "UPDATE users SET admin = TRUE WHERE role = 'admin'"

    add_reference :accounts, :user, foreign_key: true
    execute "UPDATE accounts SET user_id = created_by_id"
    change_column_null :accounts, :user_id, false
    add_index :accounts, [ :user_id, :status ]

    remove_reference :accounts, :created_by, foreign_key: { to_table: :users }
    remove_reference :accounts, :organization, foreign_key: true
    remove_index :users, :role
    remove_reference :users, :organization, foreign_key: true
    remove_column :users, :role
    drop_table :organizations
  end
end
