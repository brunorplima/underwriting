ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end

# rails/test_help opens a database connection to check the schema. Close it before
# the parallel test workers fork, so they don't inherit a writable SQLite connection
# (sqlite3 2.x closes inherited connections and warns once per worker).
# Rails 7.2+ does this itself.
ActiveRecord::Base.connection_handler.clear_all_connections!(:all)
