module Agent
  # Checks a verdict against what the agent actually saw. An engine can't cite an
  # event it didn't retrieve, or aim an action at an asset outside the signal.
  class VerdictValidator
    TECHNIQUE = /\AT\d{4}(\.\d{3})?\z/

    def initialize(verdict, signal:, retrieved_ids:)
      @verdict = verdict
      @signal = signal
      @retrieved_ids = retrieved_ids
    end

    def errors
      return [ "Output is not an object" ] unless @verdict.is_a?(Hash)

      shape_errors.presence || claim_errors + action_errors
    end

    private
      def shape_errors
        v = @verdict
        [].tap do |errors|
          errors << "Unknown verdict" unless Investigation::VERDICTS.include?(v["verdict"])
          errors << "Confidence must be an integer from 0 to 100" unless v["confidence"].is_a?(Integer) && v["confidence"].between?(0, 100)
          errors << "Summary is empty" unless v["summary"].is_a?(String) && v["summary"].present?
          errors << "injection_suspected must be true or false" unless [ true, false ].include?(v["injection_suspected"])
          errors << "open_questions must be a list of text" unless v["open_questions"].is_a?(Array) && v["open_questions"].all?(String)
          %w[claims proposed_actions].each do |key|
            errors << "#{key} must be a list of objects" unless v[key].is_a?(Array) && v[key].all?(Hash)
          end
        end
      end

      def claim_errors
        claims = @verdict["claims"]
        errors = []
        errors << "A #{@verdict["verdict"]} verdict needs at least one claim" if claims.empty? && @verdict["verdict"] != "inconclusive"

        claims.each.with_index(1) do |claim, number|
          refs = Array(claim["event_ids"])
          errors << "Claim #{number} has no statement" if claim["statement"].blank?
          errors << "Claim #{number} cites no evidence" if refs.empty?
          unseen = refs.reject { |ref| @retrieved_ids.include?(TelemetryEvent.id_from_ref(ref)) }
          errors << "Claim #{number} cites evidence the agent never retrieved: #{unseen.join(", ")}" if unseen.any?
          technique = claim["technique"]
          errors << "Claim #{number} has a malformed technique" if technique.present? && !technique.to_s.match?(TECHNIQUE)
        end
        errors
      end

      def action_errors
        @verdict["proposed_actions"].filter_map do |action|
          expected = action["kind"] == "isolate_host" ? @signal.host&.hostname : @signal.identity&.upn
          if !ResponseAction::KINDS.key?(action["kind"])
            "Unknown action #{action["kind"]}"
          elsif expected.nil? || action["target"] != expected
            "#{action["kind"]} targets an asset outside this signal"
          elsif action["rationale"].blank?
            "#{action["kind"]} has no rationale"
          end
        end
      end
  end
end
