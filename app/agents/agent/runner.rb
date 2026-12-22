module Agent
  # Runs one investigation from queued to closed or needs_review. Every exit that
  # isn't a validated, high-confidence benign verdict ends with a person.
  class Runner
    MAX_TURNS = 10
    MAX_TOOL_CALLS = 20
    MAX_COST_USD = 0.75
    MAX_SECONDS = 240

    class OverBudget < StandardError; end

    def initialize(investigation, step_delay: 0)
      @investigation = investigation
      @step_delay = step_delay
      @cost = 0
      @position = 0
    end

    def call
      return unless claim_run

      signal = TenantScope.soc { SecuritySignal.includes(:tenant, :host, :identity).find(@investigation.signal_id) }
      @toolbox = Toolbox.new(signal)
      @deadline = monotonic + MAX_SECONDS
      verdict = converse(Agent.engine(@investigation.provider, Brief.for(signal)))
      conclude(signal, verdict)
    rescue OverBudget => error
      escalate("budget_exceeded", error.message)
    rescue EngineError => error
      escalate("agent_failed", error.message)
    rescue StandardError => error
      Rails.error.report(error, handled: true)
      Rails.logger.error("investigation=#{@investigation.id} failed: #{error.class}: #{error.message}")
      escalate("agent_failed", "Unexpected error (#{error.class}).")
    end

    private
      # Duplicate job deliveries stop here.
      def claim_run
        TenantScope.soc do
          @investigation.with_lock do
            next false unless @investigation.queued?

            @investigation.update!(status: "investigating", started_at: Time.current, prompt_version: PROMPT_VERSION,
                                   model: Agent.model_for(@investigation.provider))
            @investigation.audit!("agent", "started", @investigation.model)
            true
          end
        end
      end

      def converse(engine)
        results = []
        MAX_TURNS.times do
          turn = engine.next_turn(results)
          track_usage(turn)
          return turn.verdict if turn.verdict

          raise EngineError, "The engine returned neither a tool call nor a verdict." if turn.tool_calls.empty?
          raise OverBudget, "Cost limit of $#{MAX_COST_USD} reached." if @cost > MAX_COST_USD

          results = turn.tool_calls.map { |tool_call| run_tool(tool_call) }
        end
        raise OverBudget, "No verdict after #{MAX_TURNS} turns."
      end

      def track_usage(turn)
        @cost += turn.cost_usd
        TenantScope.soc do
          @investigation.update_columns(
            input_tokens: @investigation.input_tokens + turn.input_tokens,
            output_tokens: @investigation.output_tokens + turn.output_tokens,
            cost_usd: @cost, model: turn.model || @investigation.model
          )
        end
      end

      def run_tool(tool_call)
        raise OverBudget, "Tool call limit of #{MAX_TOOL_CALLS} reached." if @position >= MAX_TOOL_CALLS
        raise OverBudget, "Time limit of #{MAX_SECONDS} seconds reached." if monotonic > @deadline

        sleep(@step_delay) if @step_delay.positive?
        started = monotonic
        content, failed =
          begin
            [ @toolbox.call(tool_call.name, tool_call.arguments), false ]
          rescue Toolbox::InvalidCall => error
            [ { error: error.message }, true ]
          end
        record_step(tool_call, content, failed, ((monotonic - started) * 1000).round)
        ToolResult.new(call: tool_call, content:, failed:)
      end

      def record_step(tool_call, content, failed, duration_ms)
        TenantScope.soc do
          @investigation.steps.create!(tenant_id: @investigation.tenant_id, position: @position += 1, tool: tool_call.name.to_s,
                                       arguments: tool_call.arguments, result: content, failed:, duration_ms:)
        end
      end

      def conclude(signal, verdict)
        errors = VerdictValidator.new(verdict, signal:, retrieved_ids: @toolbox.retrieved_ids).errors
        return escalate("invalid_output", errors.first(3).join(". ")) if errors.any?

        flagged = InjectionScan.hits(@toolbox.retrieved_events)
        injection = flagged.any? || verdict["injection_suspected"]
        reason = Disposition.escalation_reason(verdict: verdict["verdict"], confidence: verdict["confidence"],
                                               severity: signal.severity, injection:)
        findings = verdict.slice("verdict", "confidence", "summary", "open_questions").merge("injection_detected" => injection)

        TenantScope.soc do
          save_claims(verdict["claims"])
          verdict["proposed_actions"].each do |action|
            @investigation.response_actions.create!(tenant_id: @investigation.tenant_id, **action.slice("kind", "target", "rationale"))
          end
          if reason
            detail = "Found in #{flagged.map(&:ref).join(", ")}." if flagged.any?
            @investigation.escalate!(reason, detail:, **findings)
          else
            @investigation.update!(status: "closed", completed_at: Time.current, **findings)
            @investigation.audit!("agent", "auto_closed", "#{verdict["verdict"]}, #{verdict["confidence"]}% confidence")
          end
        end
      end

      def save_claims(claims)
        claims.each.with_index(1) do |claim, position|
          record = @investigation.claims.create!(tenant_id: @investigation.tenant_id, position:,
                                                 statement: claim["statement"], technique: claim["technique"].presence)
          claim["event_ids"].uniq.each do |ref|
            record.evidence_items.create!(tenant_id: @investigation.tenant_id, telemetry_event_id: TelemetryEvent.id_from_ref(ref))
          end
        end
      end

      def escalate(reason, detail)
        TenantScope.soc { @investigation.reload.escalate!(reason, detail:) }
      end

      def monotonic = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  end
end
