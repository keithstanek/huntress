class SignalsController < ApplicationController
  before_action :require_analyst, only: :create
  rate_limit to: 10, within: 1.minute, only: :create,
             with: -> { redirect_to root_path, alert: "That's a lot of signals. Wait a minute and try again." }

  def index
    @queue = SignalQueue.new(params.permit(*SignalQueue::FILTERS).to_h)
    @tenants = Tenant.order(:name)
  end

  def create
    if (investigation = Demo.simulate!)
      redirect_to investigation_path(investigation), status: :see_other
    else
      redirect_to root_path, alert: "The demo is full. Reset the demo data to add more signals."
    end
  end
end
