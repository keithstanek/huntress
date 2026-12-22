# Fictional customers and a day of signals. Every case is produced by running the
# real agent pipeline with the baseline engine, not by inserting results.
module Demo
  TENANTS = { "Alder Creek Dental" => "Healthcare", "Northfield Freight" => "Logistics",
              "Bright Harbor Accounting" => "Financial services", "Pine Street Credit Union" => "Banking" }.freeze

  # Mostly benign, like a real queue.
  MIX = %w[
    office_macro software_update rmm_script newsletter_rule bec_inbox_rule blocked_spray software_update travel_sign_in
    rmm_script prompt_injection newsletter_rule software_update sensor_gap blocked_spray rmm_script oauth_consent
    software_update travel_sign_in ransomware_precursor newsletter_rule rmm_script software_update blocked_spray
    credential_dump software_update rmm_script newsletter_rule travel_sign_in software_update blocked_spray
    rmm_script sensor_gap software_update newsletter_rule travel_sign_in rmm_script oauth_consent software_update
    blocked_spray newsletter_rule
  ].freeze

  TABLES = %w[audit_logs response_actions evidence_items claims investigation_steps investigations telemetry_events signals identities hosts tenants].freeze
  MAX_SIGNALS = 250

  module_function

  def seed!
    TenantScope.soc do
      tenants = TENANTS.map { |name, industry| Tenant.create!(name:, industry:) }
      MIX.each_with_index do |key, index|
        detected_at = (index * 11 + 4 + index % 5).minutes.ago
        investigation = open_case(key, tenants[index % tenants.size], at: detected_at, number: index, provider: "baseline")
        Agent::Runner.new(investigation).call
        backdate(investigation, detected_at, 20 + (index * 37) % 160)
      end
    end
  end

  def reset!
    ApplicationRecord.transaction do
      ApplicationRecord.connection.execute("TRUNCATE #{TABLES.join(", ")} RESTART IDENTITY")
      seed!
    end
  end

  # Adds a random signal and queues it for the agent. Returns nil when full.
  def simulate!
    TenantScope.soc do
      count = SecuritySignal.count
      next if count >= MAX_SIGNALS

      investigation = open_case(Scenarios::Library.demo_keys.sample, Tenant.order("random()").first,
                                at: Time.current, number: count, provider: Agent.provider_for_new_run)
      InvestigationJob.perform_later(investigation.id)
      investigation
    end
  end

  def open_case(key, tenant, at:, number:, provider:)
    signal = Scenarios::Library.build(key, tenant, at:, number:)
    Investigation.create!(tenant:, signal:, provider:)
  end

  # Spreads seeded runs over the day so the queue doesn't look like one instant.
  def backdate(investigation, detected_at, seconds)
    finished = detected_at + seconds.seconds
    investigation.update_columns(created_at: detected_at, started_at: detected_at + 4.seconds, completed_at: finished, updated_at: finished)
  end
end
