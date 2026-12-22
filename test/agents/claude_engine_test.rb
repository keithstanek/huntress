require "test_helper"
require "anthropic"

# Uses the real SDK against stubbed HTTP, so the request and response shapes are
# exercised without a key.
class ClaudeEngineTest < ActiveSupport::TestCase
  URL = %r{\Ahttps://api\.anthropic\.com/v1/messages}

  setup do
    @investigation = open_case("rmm_script", provider: "claude")
    @hostname = soc { @investigation.signal.host.hostname }
    @client = Anthropic::Client.new(api_key: "test-key", max_retries: 0)
  end

  def reply(stop_reason, *content)
    { status: 200, headers: { "content-type" => "application/json" },
      body: { id: "msg_1", type: "message", role: "assistant", model: "claude-opus-5-6", stop_reason:, stop_sequence: nil, content:,
              usage: { input_tokens: 1000, output_tokens: 100, cache_creation_input_tokens: 0, cache_read_input_tokens: 500 } }.to_json }
  end

  def tool_use = { type: "tool_use", id: "toolu_1", name: "get_process_tree", input: { hostname: @hostname } }

  def verdict_text
    refs = soc { TelemetryEvent.where(kind: "process").map(&:ref) }
    { type: "text", text: { verdict: "benign", confidence: 93, summary: "Patch audit run by the RMM agent.", open_questions: [], proposed_actions: [],
                            injection_suspected: false, claims: [ { statement: "The RMM agent started it.", event_ids: refs, technique: nil } ] }.to_json }
  end

  def run_engine
    client = @client
    Anthropic::Client.stub(:new, ->(**) { client }) { Agent::Runner.new(@investigation).call }
    soc { @investigation.reload }
  end

  test "runs tools, returns a verdict and records cost" do
    requests = []
    replies = [ reply("tool_use", tool_use), reply("end_turn", verdict_text) ]
    stub_request(:post, URL).to_return { |request| requests << JSON.parse(request.body); replies.shift }
    run_engine

    assert_equal [ "closed", "benign", 93 ], [ @investigation.status, @investigation.verdict, @investigation.confidence ]
    assert_equal 3000, @investigation.input_tokens
    assert_in_delta 0.0122, @investigation.cost_usd.to_f, 0.0001

    assert_equal "claude-opus-5-6", requests.first["model"]
    assert requests.first["tools"].all? { |tool| tool["strict"] }
    assert_equal "json_schema", requests.first.dig("output_config", "format", "type")
    assert_equal "default", requests.first["fallbacks"]

    assert_equal requests.first["messages"], requests.last["messages"].first(1), "history must be append-only"
    result = requests.last["messages"].last["content"].first
    assert_equal "toolu_1", result["tool_use_id"]
    assert JSON.parse(result["content"]).key?("untrusted_telemetry")
  end

  test "a refusal goes to a person" do
    stub_request(:post, URL).to_return(reply("refusal"))
    run_engine
    assert_equal "agent_failed", @investigation.escalation_reason
    assert_match "declined", @investigation.escalation_detail
  end

  test "a schema failure is retried once and never executed" do
    stub_request(:post, URL).to_return(reply("schema_enforcement_failed", tool_use))
    run_engine
    assert_requested :post, URL, times: 2
    assert_equal "agent_failed", @investigation.escalation_reason
    assert_empty soc { @investigation.steps.to_a }
  end

  test "API failures go to a person" do
    { 429 => "rate limited", 500 => "error (500)" }.each do |status, message|
      soc { @investigation.update!(status: "queued") }
      stub_request(:post, URL).to_return(status:, body: { type: "error", error: { type: "api_error", message: "x" } }.to_json, headers: { "content-type" => "application/json" })
      run_engine
      assert_equal "needs_review", @investigation.status
      assert_match message, @investigation.escalation_detail
    end
  end

  test "a timeout goes to a person" do
    stub_request(:post, URL).to_timeout
    run_engine
    assert_match "could not be reached", @investigation.escalation_detail
  end
end
