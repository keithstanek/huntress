class DemoResetsController < ApplicationController
  before_action :require_analyst
  # Shared by all visitors, so the limit is too.
  rate_limit to: 2, within: 1.minute, by: -> { "everyone" },
             with: -> { redirect_to root_path, alert: "The demo was just reset. Try again in a minute." }

  def create
    Demo.reset!
    redirect_to root_path, notice: "Demo data reset.", status: :see_other
  end
end
