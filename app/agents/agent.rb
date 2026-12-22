# The investigation agent: a loop, a fixed set of read-only tools, and engines
# that decide which tool to call next.
module Agent
  PROMPT_VERSION = "2026-12-22.1"

  # What an engine wants to do next: call tools, or finish with a verdict.
  Turn = Data.define(:tool_calls, :verdict, :input_tokens, :output_tokens, :cost_usd, :model) do
    def initialize(tool_calls: [], verdict: nil, input_tokens: 0, output_tokens: 0, cost_usd: 0, model: nil) = super
  end
  ToolCall = Data.define(:id, :name, :arguments)
  ToolResult = Data.define(:call, :content, :failed)

  # The engine could not produce a usable turn. The case goes to a person.
  class EngineError < StandardError; end

  def self.engine(provider, brief)
    case provider
    when "claude" then Engines::Claude.new(brief)
    when "baseline" then Engines::Baseline.new(brief)
    else raise ArgumentError, "unknown agent provider: #{provider.inspect}"
    end
  end

  def self.model_for(provider)
    provider == "claude" ? Rails.configuration.x.agent.model : "rules-v1"
  end

  # Live runs cost money and the demo is public, so they need a key and are
  # capped per day. Past the cap, new cases use the baseline.
  def self.provider_for_new_run
    return "baseline" unless Rails.configuration.x.agent.provider == "claude" && ENV["ANTHROPIC_API_KEY"].present?

    runs = Rails.cache.increment("live-runs:#{Date.current}", 1, expires_in: 25.hours)
    runs && runs <= Rails.configuration.x.agent.live_runs_per_day ? "claude" : "baseline"
  end
end
