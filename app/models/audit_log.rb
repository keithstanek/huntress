# Append-only: a database trigger rejects updates and deletes.
class AuditLog < ApplicationRecord
  belongs_to :tenant
  belongs_to :investigation, optional: true
end
