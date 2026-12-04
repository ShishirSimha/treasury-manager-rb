# Java/Flyway leftover in the shared treasury schema; Rails does not own it.
ActiveRecord::SchemaDumper.ignore_tables = %w[flyway_schema_history]
