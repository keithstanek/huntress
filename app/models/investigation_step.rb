class InvestigationStep < ApplicationRecord
  belongs_to :tenant
  belongs_to :investigation

  after_create_commit -> { investigation.broadcast_refresh_to investigation }
end
