# Ensures the `treasury` schema exists after `db:create`.
# Does not drop or recreate the schema on subsequent runs.
namespace :db do
  desc "Create the treasury schema if it does not already exist"
  task ensure_treasury_schema: :load_config do
    ActiveRecord::Base.establish_connection
    ActiveRecord::Base.connection.execute("CREATE SCHEMA IF NOT EXISTS treasury")
  end
end

Rake::Task["db:create"].enhance do
  Rake::Task["db:ensure_treasury_schema"].invoke
end
