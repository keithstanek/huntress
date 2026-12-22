class Investigation < ApplicationRecord
  STATUSES = %w[queued investigating needs_review closed resolved].freeze
  VERDICTS = %w[benign suspicious malicious inconclusive].freeze
  ESCALATION_REASONS = {
    "threat_found" => "The agent found a likely threat",
    "low_confidence" => "Confidence is below the auto-close threshold",
    "inconclusive" => "The evidence doesn't support a verdict",
    "injection" => "Telemetry contains text aimed at the agent",
    "critical_signal" => "Critical signals always get a human review",
    "invalid_output" => "The agent's output failed validation",
    "budget_exceeded" => "The agent reached its step, time or cost limit",
    "agent_failed" => "The agent stopped before reaching a verdict",
    "reopened" => "An analyst reopened this case"
  }.freeze
  RESOLUTION_REASONS = {
    "confirmed" => "Evidence confirms the verdict",
    "customer_confirmed" => "Customer confirmed the activity",
    "known_tooling" => "Known administrative tooling",
    "missed_context" => "Agent missed relevant context"
  }.freeze
  STALE_AFTER = 10.minutes

  belongs_to :tenant
  belongs_to :signal, class_name: "SecuritySignal"
  has_many :steps, -> { order(:position) }, class_name: "InvestigationStep"
  has_many :claims, -> { order(:position) }
  has_many :response_actions, -> { order(:id) }

  validates :status, inclusion: { in: STATUSES }
  validates :verdict, :final_verdict, inclusion: { in: VERDICTS }, allow_nil: true

  # Pages subscribe to these streams and re-fetch themselves, so rendering
  # always happens inside a request with its own scope and role.
  after_commit :broadcast_change

  STATUSES.each { |name| define_method(:"#{name}?") { status == name } }

  def active? = queued? || investigating?

  def effective_verdict = final_verdict || verdict

  def overridden? = verdict.present? && final_verdict.present? && final_verdict != verdict

  def techniques = claims.filter_map(&:technique).uniq

  def escalate!(reason, detail: nil, **attributes)
    update!(status: "needs_review", escalation_reason: reason, escalation_detail: detail,
            completed_at: Time.current, **attributes)
    audit!("agent", "escalated", reason)
  end

  def audit!(actor, action, detail = nil)
    AuditLog.create!(tenant_id:, investigation: self, actor:, action:, detail:)
  end

  # Both return false if someone else got there first.
  def resolve!(verdict:, reason:, by:)
    with_lock do
      next false unless needs_review?

      update!(status: "resolved", final_verdict: verdict, resolution_reason: reason, resolved_at: Time.current)
      audit!(by, overridden? ? "overrode_verdict" : "resolved", "#{verdict} (#{RESOLUTION_REASONS.fetch(reason)})")
      true
    end
  end

  def reopen!(by:)
    with_lock do
      next false unless closed? || resolved?

      update!(status: "needs_review", escalation_reason: "reopened", escalation_detail: nil,
              final_verdict: nil, resolution_reason: nil, resolved_at: nil)
      audit!(by, "reopened")
      true
    end
  end

  # A worker that dies mid-run leaves a case in "investigating". Hand it to a person.
  def self.escalate_stale!
    where(status: "investigating", started_at: ..STALE_AFTER.ago).find_each do |investigation|
      investigation.with_lock do
        investigation.escalate!("agent_failed", detail: "The worker stopped mid-run.") if investigation.investigating?
      end
    end
  end

  def broadcast_change
    broadcast_refresh_to self
    broadcast_refresh_to "queue"
  end
end
