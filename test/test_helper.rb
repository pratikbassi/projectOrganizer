ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require_relative "test_helpers/session_test_helper"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Workers that start a build while another is running fail, so build once before they split off.
    parallelize_before_fork { ViteRuby.instance.builder.build }

    # Each table comes after the ones it references. In any other order, Rails has to switch
    # off foreign keys, which needs a PostgreSQL superuser. (`fixtures` would sort the list.)
    self.fixture_table_names = %w[ users organizations teams memberships invitations projects project_teams columns tickets overlaps comments ]
    setup_fixture_accessors
    ActiveRecord::Base.with_connection do |connection|
      connection.truncate_tables(*connection.tables - %w[ schema_migrations ar_internal_metadata ])
    end

    # Add more helper methods to be used by all tests here...
  end
end
