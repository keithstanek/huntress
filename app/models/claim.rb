class Claim < ApplicationRecord
  belongs_to :tenant
  belongs_to :investigation
  has_many :evidence_items
  has_many :telemetry_events, -> { order(:occurred_at) }, through: :evidence_items
end
