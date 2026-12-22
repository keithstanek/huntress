module Agent
  # Decides whether a validated verdict may close a case. This is code, not a
  # prompt: the model has no say in its own autonomy.
  module Disposition
    AUTO_CLOSE_CONFIDENCE = 85

    # Returns nil to close, or the reason a person has to look.
    def self.escalation_reason(verdict:, confidence:, severity:, injection:)
      return "injection" if injection
      return "threat_found" if %w[malicious suspicious].include?(verdict)
      return "inconclusive" unless verdict == "benign"
      return "critical_signal" if severity == "critical"
      return "low_confidence" if confidence < AUTO_CLOSE_CONFIDENCE

      nil
    end
  end
end
