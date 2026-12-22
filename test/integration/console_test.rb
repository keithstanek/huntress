require "test_helper"

class ConsoleTest < ActionDispatch::IntegrationTest
  test "every page renders" do
    investigation = investigate("prompt_injection")
    EvalRun.create!(provider: "baseline", model: "rules-v1", prompt_version: "1", results: [ Evals.score(Scenarios::Library.all["rmm_script"], "baseline") ])
    event = soc { investigation.claims.first.telemetry_events.first }

    [ root_path, root_path(view: "all", severity: "high", source: "endpoint", verdict: "malicious"), root_path(tenant: "x"),
      investigation_path(investigation), telemetry_event_path(event), quality_path, audit_logs_path ].each do |path|
      get path
      assert_response :success, path
    end
  end

  test "attacker-controlled text is escaped" do
    investigation = investigate("rmm_script")
    soc { investigation.tenant.telemetry_events.where(kind: "process").first.then { |e| e.update!(payload: e.payload.merge("command_line" => "<script>alert(1)</script>")) } }

    get investigation_path(investigation)
    assert_includes response.body, "&lt;script&gt;alert(1)"
    assert_not_includes response.body, "<script>alert(1)"
  end

  test "an analyst approves an action once" do
    investigation = investigate("office_macro")
    action = soc { investigation.response_actions.first }

    patch response_action_path(action), params: { decision: "approved", reason: "active_threat" }
    assert_redirected_to investigation
    assert_equal "isolated", soc { investigation.signal.host.reload.status }

    patch response_action_path(action), params: { decision: "rejected", reason: "business_impact" }
    assert_equal "Someone already decided this action.", flash[:alert]
    assert_equal "approved", soc { action.reload.status }
    assert_equal 1, soc { AuditLog.where(action: "action_approved").count }
  end

  test "an action needs a valid reason" do
    action = soc { investigate("office_macro").response_actions.first }
    patch response_action_path(action), params: { decision: "approved", reason: "because" }
    assert_equal "proposed", soc { action.reload.status }
  end

  test "an analyst overrides a verdict, then reopens the case" do
    investigation = investigate("oauth_consent")
    patch resolve_investigation_path(investigation), params: { final_verdict: "benign", reason: "customer_confirmed" }
    soc { investigation.reload }
    assert investigation.resolved? && investigation.overridden?
    assert_equal "suspicious", investigation.verdict, "the agent's own verdict is kept"

    patch reopen_investigation_path(investigation)
    assert_equal "reopened", soc { investigation.reload.escalation_reason }
  end

  test "viewers can't change anything" do
    investigation = investigate("office_macro")
    action = soc { investigation.response_actions.first }
    patch role_path, params: { role: "viewer" }

    patch response_action_path(action), params: { decision: "approved", reason: "active_threat" }
    patch resolve_investigation_path(investigation), params: { final_verdict: "benign", reason: "confirmed" }
    post signals_path
    post demo_reset_path

    assert_equal "proposed", soc { action.reload.status }
    assert_equal "needs_review", soc { investigation.reload.status }
    assert_equal 1, soc { SecuritySignal.count }
    get investigation_path(investigation)
    assert_select "button", text: "Approve", count: 0
  end

  test "simulating a signal queues and completes an investigation" do
    tenant
    assert_enqueued_with(job: InvestigationJob) { post signals_path }
    investigation = soc { Investigation.last }
    assert_redirected_to investigation
    Agent::Runner.new(investigation).call
    assert_includes %w[closed needs_review], soc { investigation.reload.status }
  end

  test "live runs need a key and stop at the daily cap" do
    config = Rails.configuration.x.agent
    config.provider = "claude"
    assert_equal "baseline", Agent.provider_for_new_run

    ENV["ANTHROPIC_API_KEY"] = "test"
    cache = ActiveSupport::Cache::MemoryStore.new
    Rails.stub(:cache, cache) do
      config.live_runs_per_day.times { assert_equal "claude", Agent.provider_for_new_run }
      assert_equal "baseline", Agent.provider_for_new_run
    end
  ensure
    config.provider = "baseline"
    ENV.delete("ANTHROPIC_API_KEY")
  end
end
