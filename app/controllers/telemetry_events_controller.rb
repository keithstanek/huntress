class TelemetryEventsController < ApplicationController
  def show
    @event = TelemetryEvent.includes(:tenant, :host, :identity).find(params[:id])
    @claims = Claim.joins(:evidence_items).where(evidence_items: { telemetry_event_id: @event.id }).order(:position)
  end
end
