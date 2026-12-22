require "test_helper"

class VerdictValidatorTest < ActiveSupport::TestCase
  setup do
    @investigation = open_case("office_macro")
    @signal = soc { @investigation.signal.tap(&:host).tap(&:identity) }
    @verdict = {
      "verdict" => "malicious", "confidence" => 90, "summary" => "Bad.", "open_questions" => [], "injection_suspected" => false,
      "claims" => [ { "statement" => "It ran.", "event_ids" => [ "evt_1" ], "technique" => "T1059.001" } ],
      "proposed_actions" => [ { "kind" => "isolate_host", "target" => @signal.host.hostname, "rationale" => "Stop it." } ]
    }
  end

  def errors(**changes)
    Agent::VerdictValidator.new(@verdict.merge(changes.stringify_keys), signal: @signal, retrieved_ids: Set[1]).errors
  end

  test "accepts a well-formed verdict" do
    assert_empty errors
  end

  test "rejects bad shapes without raising" do
    assert_not_empty Agent::VerdictValidator.new(nil, signal: @signal, retrieved_ids: Set[]).errors
    assert_not_empty errors(verdict: "fine")
    assert_not_empty errors(confidence: 101)
    assert_not_empty errors(confidence: "90")
    assert_not_empty errors(claims: "none")
    assert_not_empty errors(injection_suspected: nil)
  end

  test "requires evidence for every claim" do
    assert_match "at least one claim", errors(claims: []).first
    assert_match "cites no evidence", errors(claims: [ { "statement" => "x", "event_ids" => [], "technique" => nil } ]).first
    assert_match "never retrieved", errors(claims: [ { "statement" => "x", "event_ids" => [ "evt_1; DROP" ], "technique" => nil } ]).first
  end

  test "rejects actions aimed at other assets" do
    assert_match "outside this signal", errors(proposed_actions: [ { "kind" => "isolate_host", "target" => "OTHER-1", "rationale" => "x" } ]).first
    assert_match "outside this signal", errors(proposed_actions: [ { "kind" => "disable_identity", "target" => "a@b.example", "rationale" => "x" } ]).first
    assert_match "Unknown action", errors(proposed_actions: [ { "kind" => "wipe_host", "target" => @signal.host.hostname, "rationale" => "x" } ]).first
  end
end
