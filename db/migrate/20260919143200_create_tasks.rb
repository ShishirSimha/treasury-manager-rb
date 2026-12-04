class CreateTasks < ActiveRecord::Migration[8.1]
  def change
    create_table :tasks do |t|
      t.references :taskable, polymorphic: true, null: false
      t.references :maker, null: false, foreign_key: { to_table: :users }
      t.references :checker, foreign_key: { to_table: :users }
      t.string :status, null: false, default: "PENDING"
      t.string :action, null: false
      t.text :comment

      t.timestamps
    end

    add_index :tasks, :status
    add_index :tasks, [ :status, :created_at ]
  end
end
