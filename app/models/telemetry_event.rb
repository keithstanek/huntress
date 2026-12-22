class TelemetryEvent < ApplicationRecord
  KINDS = %w[process network file persistence credential_access sign_in mailbox_rule oauth_grant directory sensor].freeze

  belongs_to :tenant
  belongs_to :host, optional: true
  belongs_to :identity, optional: true

  validates :kind, inclusion: { in: KINDS }

  def ref = "evt_#{id}"

  def self.id_from_ref(ref) = ref.to_s[/\Aevt_(\d{1,18})\z/, 1]&.to_i

  # One line for tables and timelines. Contents are attacker-influenced.
  def headline
    p = payload
    case kind
    when "process" then p["command_line"]
    when "network" then "#{p["process"]} → #{p["destination"]}:#{p["port"]}"
    when "file" then "#{p["action"]} #{p["path"]}"
    when "persistence" then "#{p["mechanism"]}: #{p["name"]} → #{p["target"]}"
    when "credential_access" then "#{p["process"]} opened #{p["target"]}"
    when "sign_in" then "#{p["result"]} sign-in from #{p["city"]}, #{p["country"]} (#{p["ip"]})"
    when "mailbox_rule" then "Rule “#{p["name"]}”: #{p["effect"]}"
    when "oauth_grant" then "Consent to “#{p["app"]}”: #{Array(p["scopes"]).join(", ")}"
    when "directory" then p["detail"]
    when "sensor" then p["detail"]
    end
  end
end
