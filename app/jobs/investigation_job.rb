class InvestigationJob < ApplicationJob
  queue_as :default
  self.enqueue_after_transaction_commit = true
  discard_on ActiveRecord::RecordNotFound # the demo was reset

  def perform(investigation_id)
    investigation = TenantScope.soc do
      Investigation.escalate_stale!
      Investigation.find(investigation_id)
    end
    delay = investigation.provider == "baseline" ? Rails.configuration.x.agent.step_delay : 0
    Agent::Runner.new(investigation, step_delay: delay).call
  end
end
