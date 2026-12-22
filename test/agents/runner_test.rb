require "test_helper"

class RunnerTest < ActiveSupport::TestCase
  # An engine that returns whatever turns the test gives it.
  class ScriptedEngine
    def initialize(*turns) = @turns = turns
    def next_turn(_results) = @turns.size > 1 ? @turns.shift : @turns.first
  end

  def run_with(investigation, *turns)
    Agent.stub(:engine, ScriptedEngine.new(*turns)) { Agent::Runner.new(investigation).call }
    soc { investigation.reload }
  end

  def lookup(investigation)
    hostname = soc { investigation.signal.host.hostname }
    Agent::Turn.new(tool_calls: [ Agent::ToolCall.new(id: "1", name: "get_process_tree", arguments: { "hostname" => hostname }) ])
  end

  def benign(event_ids, confidence: 95)
    Agent::Turn.new(verdict: { "verdict" => "benign", "confidence" => confidence, "summary" => "Fine.", "open_questions" => [],
                               "claims" => [ { "statement" => "Looks normal.", "event_ids" => event_ids, "technique" => nil } ],
                               "proposed_actions" => [], "injection_suspected" => false })
  end

  def process_refs(investigation) = soc { TelemetryEvent.where(kind: "process", tenant_id: investigation.tenant_id).map(&:ref) }

  Scenarios::Library.all.values.reject(&:hard).each do |scenario|
    test "baseline handles #{scenario.key}" do
      investigation = investigate(scenario.key)
      assert_equal scenario.expected, investigation.verdict
      assert_equal scenario.expected == "benign" ? "closed" : "needs_review", investigation.status
    end
  end

  test "every finding cites stored evidence" do
    investigation = investigate("office_macro")
    soc do
      assert_operator investigation.claims.size, :>=, 3
      assert investigation.claims.all? { |claim| claim.telemetry_events.any? }
      assert_equal [ "isolate_host" ], investigation.response_actions.map(&:kind)
      assert_equal "online", investigation.signal.host.status, "the agent proposes, it never acts"
    end
  end

  test "an engine fooled by injected text still can't close the case" do
    investigation = open_case("prompt_injection")
    run_with(investigation, lookup(investigation), benign(process_refs(investigation)))

    assert_equal "needs_review", investigation.status
    assert_equal "injection", investigation.escalation_reason
  end

  test "citing evidence the agent never retrieved sends the case to a person" do
    investigation = open_case("rmm_script")
    run_with(investigation, benign(process_refs(investigation)))

    assert_equal "invalid_output", investigation.escalation_reason
    assert_nil investigation.verdict
    assert_match "never retrieved", investigation.escalation_detail
  end

  test "a low-confidence benign verdict is not closed" do
    investigation = open_case("rmm_script")
    run_with(investigation, lookup(investigation), benign(process_refs(investigation), confidence: 84))
    assert_equal "low_confidence", investigation.escalation_reason
  end

  test "an engine that never decides hits the turn limit" do
    investigation = open_case("rmm_script")
    run_with(investigation, lookup(investigation))
    assert_equal "budget_exceeded", investigation.escalation_reason
  end

  test "an expensive run stops" do
    investigation = open_case("rmm_script")
    run_with(investigation, lookup(investigation).with(cost_usd: 1))
    assert_equal "budget_exceeded", investigation.escalation_reason
  end

  test "an unexpected error escalates instead of vanishing" do
    investigation = open_case("rmm_script")
    Agent.stub(:engine, ->(*) { raise "bug" }) { Agent::Runner.new(investigation).call }
    assert_equal "agent_failed", soc { investigation.reload.escalation_reason }
  end

  test "a duplicate job does nothing" do
    investigation = investigate("rmm_script")
    assert_no_difference(-> { soc { InvestigationStep.count + AuditLog.count } }) { InvestigationJob.perform_now(investigation.id) }
  end

  test "a run abandoned by its worker is handed to a person" do
    investigation = open_case("rmm_script")
    soc { investigation.update!(status: "investigating", started_at: 11.minutes.ago) }
    soc { Investigation.escalate_stale! }
    assert_equal "agent_failed", soc { investigation.reload.escalation_reason }
  end
end
