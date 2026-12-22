ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require "minitest/mock"
require "webmock/minitest"

class ActiveSupport::TestCase
  include ActiveJob::TestHelper

  def tenant(name = "Test Dental") = Tenant.create!(name:, industry: "Healthcare")

  def open_case(key, in_tenant: tenant, provider: "baseline", number: 1)
    TenantScope.soc { Demo.open_case(key, in_tenant, at: Time.current, number:, provider:) }
  end

  def investigate(key, **) = open_case(key, **).tap { |investigation| Agent::Runner.new(investigation).call }.then { |i| soc { i.reload } }

  def soc(&) = TenantScope.soc(&)
end
