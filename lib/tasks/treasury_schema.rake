# Ensures the `treasury` schema exists. Does not drop it on subsequent runs.
namespace :db do
  desc "Create the treasury schema if it does not already exist"
  task ensure_treasury_schema: :load_config do
    ActiveRecord::Base.establish_connection
    ActiveRecord::Base.connection.execute("CREATE SCHEMA IF NOT EXISTS treasury")
    ActiveRecord::Base.connection.execute("SET search_path TO treasury")
  end
end

Rake::Task["db:create"].enhance do
  Rake::Task["db:ensure_treasury_schema"].invoke
end

%w[db:schema:load db:test:load_schema db:test:prepare].each do |task_name|
  Rake::Task[task_name].enhance([ "db:ensure_treasury_schema" ]) if Rake::Task.task_defined?(task_name)
end
