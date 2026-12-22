class Tenant < ApplicationRecord
  has_many :hosts
  has_many :identities
  has_many :signals, class_name: "SecuritySignal"
  has_many :telemetry_events
  has_many :investigations
end
