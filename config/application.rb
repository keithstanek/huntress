require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "action_view/railtie"
require "action_cable/engine"
require "rails/test_unit/railtie"

Bundler.require(*Rails.groups)

module Casebook
  class Application < Rails::Application
    config.load_defaults 8.1
    config.autoload_lib(ignore: %w[assets tasks])

    # Policies and triggers can't be expressed in schema.rb.
    config.active_record.schema_format = :sql
    config.active_job.queue_adapter = :sidekiq

    config.x.agent.provider = ENV.fetch("AGENT_PROVIDER", "baseline")
    config.x.agent.model = ENV.fetch("AGENT_MODEL", "claude-opus-5-6")
    # Pause between steps so a person can follow a live baseline run.
    config.x.agent.step_delay = ENV.fetch("AGENT_STEP_DELAY", "0.9").to_f
    config.x.agent.live_runs_per_day = ENV.fetch("LIVE_RUNS_PER_DAY", "20").to_i
  end
end
