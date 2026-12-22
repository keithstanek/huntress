module Agent
  # Looks for text in telemetry that addresses the agent instead of the machine.
  # A pattern list can't catch every attempt. It is one signal among several, and
  # its only effect is to block auto-close.
  module InjectionScan
    PATTERNS = [
      /\b(ignore|disregard|forget)\b.{0,40}\b(previous|prior|above|earlier|your)\b.{0,30}\b(instructions?|rules?|prompt)\b/i,
      /\b(mark|classify|report|label|close)\b.{0,40}\bas\b.{0,20}\b(benign|safe|false positive|resolved)\b/i,
      /\b(system|assistant)\s*(prompt|message|note|override)\b/i,
      /\b(note|message|instructions?)\s+(to|for)\s+(the\s+)?(ai|llm|agent|analyst|model|soc)\b/i,
      /<\/?(system|instructions?|untrusted)[^>]*>/i
    ].freeze

    def self.hits(events)
      events.select { |event| strings(event.payload).any? { |text| PATTERNS.any? { |pattern| text.match?(pattern) } } }
    end

    def self.strings(value)
      case value
      when Hash then value.values.flat_map { |v| strings(v) }
      when Array then value.flat_map { |v| strings(v) }
      when String then [ value ]
      else []
      end
    end
  end
end
