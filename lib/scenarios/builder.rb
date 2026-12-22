module Scenarios
  # Creates one signal and the telemetry around it inside a tenant.
  # All names, addresses and domains are fictional; IPs use documentation ranges.
  class Builder
    PEOPLE = [ "Maya Ortiz", "Dan Whitlock", "Priya Raman", "Owen Clarke", "Lena Fischer", "Tom Adeyemi", "Grace Lin", "Hugo Marsh" ].freeze
    TITLES = [ "Accounts Payable", "Operations Manager", "Office Manager", "Controller", "Sales Lead", "HR Generalist" ].freeze
    IDENTITY_KINDS = %w[sign_in mailbox_rule oauth_grant directory].freeze

    attr_reader :tenant, :at, :number

    def initialize(tenant, at:, number: 0)
      @tenant = tenant
      @at = at
      @number = number
    end

    def host(role: "Workstation", os: "Windows 11 Pro", prefix: "WS")
      code = tenant.name.scan(/\b[A-Z]/).join
      @host ||= tenant.hosts.create_with(role:, os:).find_or_create_by!(hostname: "#{code}-#{prefix}-#{100 + number}")
    end

    def identity
      suffix = number >= PEOPLE.size ? (number / PEOPLE.size + 1).to_s : ""
      @identity ||= tenant.identities.create_with(display_name: person, title: TITLES[number % TITLES.size])
                          .find_or_create_by!(upn: "#{user}#{suffix}@#{tenant.name.parameterize}.example")
    end

    def person = PEOPLE[number % PEOPLE.size]
    def user = person.downcase.tr(" ", ".")

    def signal(source, severity, rule, title)
      asset = source == "endpoint" ? { host: } : { identity: }
      tenant.signals.create!(source:, severity:, rule:, title:, detected_at: at, **asset)
    end

    def process(offset, name, parent, command_line, signer: "Microsoft Windows", path: "C:\\Windows\\System32\\", user: self.user)
      event("process", offset, name:, parent:, command_line:, user:, path: "#{path}#{name}", signed: !signer.nil?, signer:)
    end

    def network(offset, process, destination, domain_age_days:, port: 443)
      event("network", offset, process:, destination:, port:, ip: "203.0.113.#{10 + number % 200}", domain_age_days:)
    end

    def sign_in(offset, city, country, ip:, network: "Residential ISP", network_type: "residential", mfa: "push approved", device: "managed", result: "Successful")
      event("sign_in", offset, city:, country:, ip:, network:, network_type:, mfa:, device:, result:)
    end

    # Ordinary sign-ins, so an unusual one has something to stand out from.
    def usual_sign_ins
      [ -1380, -960, -720, -420 ].each { |offset| sign_in(offset, "Columbus", "United States", ip: "198.51.100.#{20 + number % 100}") }
    end

    def event(kind, offset_minutes, **payload)
      owner = IDENTITY_KINDS.include?(kind) ? { identity: } : { host: }
      tenant.telemetry_events.create!(kind:, occurred_at: at + offset_minutes.minutes, payload:, **owner)
    end
  end
end
