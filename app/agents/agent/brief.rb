module Agent
  # What an engine is told about a signal before it starts.
  Brief = Data.define(:source, :rule, :title, :severity, :detected_at, :hostname, :upn) do
    def self.for(signal)
      new(source: signal.source, rule: signal.rule, title: signal.title, severity: signal.severity,
          detected_at: signal.detected_at.iso8601, hostname: signal.host&.hostname, upn: signal.identity&.upn)
    end
  end
end
