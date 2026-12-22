class ApplicationController < ActionController::Base
  ROLES = %w[analyst viewer].freeze

  allow_browser versions: :modern
  before_action :load_role
  around_action :scope_to_soc

  helper_method :analyst?

  private
    # The demo has no accounts: every visitor starts as an analyst and can switch
    # to the read-only role. A real deployment would take the role from SSO.
    def load_role
      session[:role] = "analyst" unless ROLES.include?(session[:role])
    end

    def scope_to_soc(&) = TenantScope.soc(&)

    def analyst? = session[:role] == "analyst"

    def require_analyst
      redirect_back_or_to root_path, alert: "Viewers can't make changes. Switch to the analyst role first." unless analyst?
    end

    def actor = "demo analyst"
end
