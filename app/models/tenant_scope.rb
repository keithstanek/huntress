# Sets which rows Postgres row-level security lets the current transaction see.
# With no scope set, tenant tables return nothing.
#
#   TenantScope.soc { ... }          analysts, who work across all tenants
#   TenantScope.only(tenant) { ... } agent tools, which must stay in one tenant
module TenantScope
  module_function

  def soc(&) = apply("soc", "", &)

  def only(tenant, &) = apply("tenant", tenant.id.to_s, &)

  # Superusers and BYPASSRLS roles skip every policy, silently.
  def enforced?
    ApplicationRecord.connection.select_value("SELECT NOT (rolsuper OR rolbypassrls) FROM pg_roles WHERE rolname = current_user")
  end

  # Settings are transaction-local, so they can't leak through the connection
  # pool. On an exception the savepoint rollback restores the outer scope.
  def apply(scope, tenant_id)
    ApplicationRecord.transaction(requires_new: true) do
      previous = read
      write(scope, tenant_id)
      result = yield
      write(*previous)
      result
    end
  end

  def read
    ApplicationRecord.uncached do
      ApplicationRecord.connection.select_rows(
        "SELECT current_setting('app.scope', true), current_setting('app.tenant_id', true)"
      ).first.map(&:to_s)
    end
  end

  # Also turns row_security on. Loading structure.sql turns it off, a connection
  # pooler can pass that session on to the app, and scoped queries would raise.
  def write(scope, tenant_id)
    connection = ApplicationRecord.connection
    connection.execute(
      "SELECT set_config('app.scope', #{connection.quote(scope)}, true), " \
      "set_config('app.tenant_id', #{connection.quote(tenant_id)}, true), " \
      "set_config('row_security', 'on', true)"
    )
    connection.clear_query_cache
  end
end
