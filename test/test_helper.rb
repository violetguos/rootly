ENV["RAILS_ENV"] ||= "test"
ENV["SLACK_SIGNING_SECRET"] ||= "test_signing_secret_for_ci"
ENV["SLACK_BOT_TOKEN"] ||= "test_bot_token_for_ci"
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
