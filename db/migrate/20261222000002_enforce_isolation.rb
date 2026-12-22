# Two guarantees that live in the database so application bugs can't undo them:
# tenant rows are invisible outside a TenantScope, and audit rows never change.
class EnforceIsolation < ActiveRecord::Migration[8.1]
  TABLES = %w[
    hosts identities signals telemetry_events investigations investigation_steps
    claims evidence_items response_actions audit_logs
  ].freeze

  def up
    TABLES.each do |table|
      execute <<~SQL
        ALTER TABLE #{table} ENABLE ROW LEVEL SECURITY;
        ALTER TABLE #{table} FORCE ROW LEVEL SECURITY;
        CREATE POLICY tenant_isolation ON #{table} USING (
          current_setting('app.scope', true) = 'soc'
          OR tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::bigint
        );
      SQL
    end

    execute <<~SQL
      CREATE FUNCTION reject_audit_change() RETURNS trigger LANGUAGE plpgsql AS $$
      BEGIN
        RAISE EXCEPTION 'audit_logs is append-only';
      END $$;
      CREATE TRIGGER audit_logs_append_only BEFORE UPDATE OR DELETE ON audit_logs
        FOR EACH ROW EXECUTE FUNCTION reject_audit_change();
    SQL
  end

  def down
    execute "DROP TRIGGER audit_logs_append_only ON audit_logs; DROP FUNCTION reject_audit_change();"
    TABLES.each do |table|
      execute "DROP POLICY tenant_isolation ON #{table}; ALTER TABLE #{table} NO FORCE ROW LEVEL SECURITY; ALTER TABLE #{table} DISABLE ROW LEVEL SECURITY;"
    end
  end
end
