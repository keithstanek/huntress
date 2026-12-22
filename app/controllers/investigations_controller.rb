class InvestigationsController < ApplicationController
  before_action :require_analyst, except: :show
  before_action :load_investigation

  def show
    @signal = @investigation.signal
    @steps = @investigation.steps.to_a
    @claims = @investigation.claims.includes(:telemetry_events).to_a
    @events = events_read_by_agent
    @claim_numbers = @claims.each_with_object(Hash.new { |hash, id| hash[id] = [] }) do |claim, numbers|
      claim.telemetry_events.each { |event| numbers[event.id] << claim.position }
    end
  end

  def resolve
    verdict, reason = params.values_at(:final_verdict, :reason)
    unless Investigation::VERDICTS.include?(verdict) && Investigation::RESOLUTION_REASONS.key?(reason)
      return redirect_to @investigation, alert: "Choose a verdict and a reason to resolve this case."
    end

    if @investigation.resolve!(verdict:, reason:, by: actor)
      redirect_to @investigation, notice: "Case resolved as #{verdict}.", status: :see_other
    else
      redirect_to @investigation, alert: "This case is no longer waiting for review.", status: :see_other
    end
  end

  def reopen
    if @investigation.reopen!(by: actor)
      redirect_to @investigation, notice: "Case reopened for review.", status: :see_other
    else
      redirect_to @investigation, alert: "Only closed cases can be reopened.", status: :see_other
    end
  end

  private
    def load_investigation
      @investigation = Investigation.includes(:tenant, signal: %i[host identity]).find(params[:id])
    end

    def events_read_by_agent
      refs = @steps.flat_map { |step| Array(step.result["events"]).pluck("id") }
      @investigation.tenant.telemetry_events.where(id: refs.filter_map { |ref| TelemetryEvent.id_from_ref(ref) }).order(:occurred_at, :id).to_a
    end
end
