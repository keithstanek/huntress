require "test_helper"

class IsolationTest < ActiveSupport::TestCase
  setup do
    @ours, @theirs = tenant("Ours"), tenant("Theirs")
    @our_case = open_case("office_macro", in_tenant: @ours)
    @their_case = open_case("office_macro", in_tenant: @theirs, number: 2)
  end

  test "the database role can't bypass row-level security" do
    assert TenantScope.enforced?
  end

  test "nothing is visible without a scope" do
    assert_equal 0, Investigation.count
    assert_equal 0, TelemetryEvent.count
  end

  test "a tenant scope hides other tenants even from unfiltered queries" do
    TenantScope.only(@ours) { assert_equal [ @ours.id ], TelemetryEvent.distinct.pluck(:tenant_id) }
  end

  test "a tenant scope can't write rows for another tenant" do
    assert_raises(ActiveRecord::StatementInvalid) do
      TenantScope.only(@ours) { Host.create!(tenant: @theirs, hostname: "X", os: "x", role: "x") }
    end
  end

  test "scopes nest and restore, including after an error" do
    soc do
      TenantScope.only(@ours) { assert_equal 1, Investigation.count }
      assert_equal 2, Investigation.count
      assert_raises(RuntimeError) { TenantScope.only(@ours) { raise "boom" } }
      assert_equal 2, Investigation.count
    end
    assert_equal 0, Investigation.count
  end

  test "scopes work on a pooled connection that arrives with row_security off" do
    ApplicationRecord.connection.execute("SET row_security = off")
    TenantScope.only(@ours) { assert_equal [ @ours.id ], TelemetryEvent.distinct.pluck(:tenant_id) }
  ensure
    ApplicationRecord.connection.execute("RESET row_security")
  end

  test "agent tools can't reach another tenant's assets" do
    toolbox = soc { Agent::Toolbox.new(@our_case.signal) }
    their_host = soc { @their_case.signal.host.hostname }

    error = assert_raises(Agent::Toolbox::InvalidCall) { toolbox.call("get_process_tree", { "hostname" => their_host }) }
    assert_match "No such host", error.message
    assert_empty toolbox.retrieved_ids
  end

  test "audit entries can't be changed or deleted" do
    soc { @our_case.audit!("agent", "started") }
    assert_raises(ActiveRecord::StatementInvalid) { soc { AuditLog.update_all(actor: "someone else") } }
    assert_raises(ActiveRecord::StatementInvalid) { soc { AuditLog.delete_all } }
  end
end
