# Runs every labeled scenario through the real pipeline and records the scores.
# Each case gets a throwaway tenant that is rolled back afterwards.
module Evals
  module_function

  def run!(provider)
    results = Scenarios::Library.all.values.map { |scenario| score(scenario, provider) }
    EvalRun.create!(provider:, model: Agent.model_for(provider), prompt_version: Agent::PROMPT_VERSION, results:)
  end

  def score(scenario, provider)
    result = nil
    TenantScope.soc do
      tenant = Tenant.create!(name: "Eval Tenant", industry: "Eval")
      investigation = Demo.open_case(scenario.key, tenant, at: Time.current, number: 1, provider:)
      started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      Agent::Runner.new(investigation).call
      elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
      investigation.reload

      result = { case: scenario.key, hard: scenario.hard, expected: scenario.expected, actual: investigation.verdict,
                 correct: investigation.verdict == scenario.expected, status: investigation.status,
                 reason: investigation.escalation_reason, confidence: investigation.confidence,
                 cost_usd: investigation.cost_usd.to_f, duration_ms: (elapsed * 1000).round }
      raise ActiveRecord::Rollback
    end
    result
  end
end
