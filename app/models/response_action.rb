class ResponseAction < ApplicationRecord
  KINDS = {
    "isolate_host" => "Isolate host",
    "disable_identity" => "Disable account",
    "remove_inbox_rule" => "Remove inbox rule",
    "revoke_app_consent" => "Revoke app consent"
  }.freeze
  IMPACTS = {
    "isolate_host" => "The host loses all network access except to the SOC. Its user can't work until it is released.",
    "disable_identity" => "The user is signed out everywhere and can't sign in until the account is restored.",
    "remove_inbox_rule" => "The rule is deleted. Mail it already moved or forwarded is not recovered.",
    "revoke_app_consent" => "The app loses access to this user's data immediately."
  }.freeze
  APPROVAL_REASONS = {
    "active_threat" => "Active threat, evidence reviewed",
    "containment" => "Precautionary containment",
    "customer_request" => "Customer asked for it"
  }.freeze
  REJECTION_REASONS = {
    "business_impact" => "Business impact is too high",
    "insufficient_evidence" => "Evidence doesn't justify it",
    "already_contained" => "Already contained another way"
  }.freeze

  belongs_to :tenant
  belongs_to :investigation

  validates :kind, inclusion: { in: KINDS.keys }
  validates :status, inclusion: { in: %w[proposed approved rejected] }

  def proposed? = status == "proposed"
  def label = KINDS.fetch(kind)
  def impact = IMPACTS.fetch(kind)

  # Containment is simulated: only the demo's own records change.
  def decide!(decision, by:, reason:)
    reasons = decision == "approved" ? APPROVAL_REASONS : REJECTION_REASONS
    raise ArgumentError, "unknown reason" unless reasons.key?(reason)

    with_lock do
      return false unless proposed?

      update!(status: decision, decided_by: by, decision_reason: reason, decided_at: Time.current)
      apply_containment if decision == "approved"
      investigation.audit!(by, "action_#{decision}", "#{label}: #{target} (#{reasons[reason]})")
      investigation.touch
    end
    true
  end

  private
    def apply_containment
      case kind
      when "isolate_host" then Host.find_by!(tenant_id:, hostname: target).update!(status: "isolated")
      when "disable_identity" then Identity.find_by!(tenant_id:, upn: target).update!(status: "disabled")
      end
    end
end
