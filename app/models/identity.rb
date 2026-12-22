class Identity < ApplicationRecord
  belongs_to :tenant
  has_many :telemetry_events
end
