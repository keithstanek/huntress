class EvidenceItem < ApplicationRecord
  belongs_to :tenant
  belongs_to :claim
  belongs_to :telemetry_event
end
