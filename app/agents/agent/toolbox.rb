module Agent
  # Read-only telemetry queries, locked to one tenant. The tenant comes from the
  # signal, never from the engine. Each query also runs inside TenantScope, so a
  # missing filter here still can't return another tenant's rows.
  class Toolbox
    MAX_EVENTS = 40
    ASSET = { type: "string", description: "Exact hostname or user principal name from the signal or an earlier result." }.freeze

    DEFINITIONS = [
      { name: "get_host_context", required: %w[hostname], properties: { hostname: ASSET },
        description: "Role, OS, status and sensor health of a host. Call this first for endpoint signals: sensor gaps mean missing telemetry, not a quiet host." },
      { name: "get_process_tree", required: %w[hostname], properties: { hostname: ASSET },
        description: "Processes recorded on a host around the signal, in time order, with parent, user, signer and full command line." },
      { name: "get_sign_ins", required: %w[upn], properties: { upn: ASSET },
        description: "Sign-ins for a user around the signal: location, network owner, MFA result and device state." },
      { name: "get_mailbox_rules", required: %w[upn], properties: { upn: ASSET },
        description: "Inbox rules created or changed for a user, including forwarding targets." },
      { name: "search_events", required: %w[asset kinds],
        properties: {
          asset: ASSET,
          kinds: { type: "array", items: { type: "string", enum: TelemetryEvent::KINDS },
                   description: "Event kinds to return." }
        },
        description: "Other telemetry for a host or user around the signal, such as network, file, persistence, credential_access, oauth_grant or directory events." }
    ].map(&:freeze).freeze

    class InvalidCall < StandardError; end

    attr_reader :retrieved_ids

    def initialize(signal)
      @signal = signal
      @tenant = signal.tenant
      @retrieved_ids = Set.new
    end

    def call(name, arguments)
      definition = DEFINITIONS.find { |tool| tool[:name] == name } or raise InvalidCall, "Unknown tool #{name}"
      arguments = arguments.to_h.stringify_keys
      missing = definition[:required] - arguments.keys
      raise InvalidCall, "Missing #{missing.join(", ")}" if missing.any?

      TenantScope.only(@tenant) { send(name, arguments) }
    end

    # Telemetry the agent has seen, for the injection scan and the validator.
    def retrieved_events
      TenantScope.only(@tenant) { events.where(id: retrieved_ids.to_a).to_a }
    end

    private
      def get_host_context(args)
        host = find_host(args["hostname"])
        { hostname: host.hostname, os: host.os, role: host.role, status: host.status,
          events: present(events.where(host:, kind: "sensor")) }
      end

      def get_process_tree(args)
        { events: present(events.where(host: find_host(args["hostname"]), kind: "process")) }
      end

      def get_sign_ins(args)
        identity = find_identity(args["upn"])
        { user: identity.display_name, title: identity.title, status: identity.status,
          events: present(events.where(identity:, kind: "sign_in")) }
      end

      def get_mailbox_rules(args)
        { events: present(events.where(identity: find_identity(args["upn"]), kind: "mailbox_rule")) }
      end

      def search_events(args)
        kinds = Array(args["kinds"]) & TelemetryEvent::KINDS
        raise InvalidCall, "No valid event kinds" if kinds.empty?

        host = Host.find_by(tenant: @tenant, hostname: args["asset"].to_s)
        scope = host ? { host: } : { identity: find_identity(args["asset"]) }
        { events: present(events.where(kind: kinds, **scope)) }
      end

      def events
        TelemetryEvent.where(tenant: @tenant)
      end

      def find_host(name)
        Host.find_by(tenant: @tenant, hostname: name.to_s) or raise InvalidCall, "No such host in this tenant"
      end

      def find_identity(upn)
        Identity.find_by(tenant: @tenant, upn: upn.to_s) or raise InvalidCall, "No such asset in this tenant"
      end

      def present(scope)
        window = (@signal.detected_at - 24.hours)..(@signal.detected_at + 24.hours)
        rows = scope.where(occurred_at: window).order(:occurred_at).limit(MAX_EVENTS).to_a
        @retrieved_ids.merge(rows.map(&:id))
        rows.map { |event| { id: event.ref, kind: event.kind, at: event.occurred_at.iso8601, data: event.payload } }
      end
  end
end
