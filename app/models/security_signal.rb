# Named to avoid Ruby's own Signal module.
class SecuritySignal < ApplicationRecord
  self.table_name = "signals"

  SOURCES = %w[endpoint identity m365].freeze
  SEVERITIES = %w[critical high medium low].freeze

  belongs_to :tenant
  belongs_to :host, optional: true
  belongs_to :identity, optional: true
  has_one :investigation, foreign_key: :signal_id, inverse_of: :signal

  validates :source, inclusion: { in: SOURCES }
  validates :severity, inclusion: { in: SEVERITIES }

  def asset_name = host&.hostname || identity&.upn
end
