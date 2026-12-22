class ResponseActionsController < ApplicationController
  before_action :require_analyst

  def update
    action = ResponseAction.find(params[:id])
    decision, reason = params.values_at(:decision, :reason)
    reasons = { "approved" => ResponseAction::APPROVAL_REASONS, "rejected" => ResponseAction::REJECTION_REASONS }[decision]

    if !reasons&.key?(reason)
      redirect_to action.investigation, alert: "Choose a reason to #{decision == "rejected" ? "reject" : "approve"} this action."
    elsif action.decide!(decision, by: actor, reason:)
      message = decision == "approved" ? "#{action.label} approved. The demo simulates the change." : "#{action.label} rejected."
      redirect_to action.investigation, notice: message, status: :see_other
    else
      redirect_to action.investigation, alert: "Someone already decided this action.", status: :see_other
    end
  end
end
