# The `treasury` schema is created once (out of band). Never dump CREATE SCHEMA.
ActiveSupport.on_load(:active_record) do
  ActiveRecord::ConnectionAdapters::PostgreSQL::SchemaDumper.class_eval do
    def schemas(_stream); end
  end
end
