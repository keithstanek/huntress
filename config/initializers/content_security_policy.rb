# Telemetry is attacker-influenced, so the page allows only its own assets.
Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.img_src     :self, :data
    policy.object_src  :none
    policy.base_uri    :none
    policy.frame_ancestors :none
    policy.form_action :self
    policy.script_src  :self
    policy.style_src   :self
    policy.connect_src :self
  end

  # ApplicationController writes the role on every request, so the session has an id.
  config.content_security_policy_nonce_generator = ->(request) { request.session.id.to_s }
  config.content_security_policy_nonce_directives = %w[script-src style-src]
end
