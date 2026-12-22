module ApplicationHelper
  SEVERITY_COLORS = { "critical" => "text-critical", "high" => "text-high", "medium" => "text-medium", "low" => "text-low" }.freeze
  VERDICT_COLORS = { "malicious" => "text-critical", "suspicious" => "text-high", "benign" => "text-good", "inconclusive" => "text-medium" }.freeze
  STATUS_LABELS = { "queued" => "Queued", "investigating" => "Investigating", "needs_review" => "Needs review",
                    "closed" => "Closed by agent", "resolved" => "Resolved" }.freeze
  SOURCE_LABELS = { "endpoint" => "Endpoint", "identity" => "Identity", "m365" => "Microsoft 365" }.freeze
  TOOL_LABELS = { "get_host_context" => "Checked host context", "get_process_tree" => "Read process tree",
                  "get_sign_ins" => "Read sign-ins", "get_mailbox_rules" => "Read inbox rules", "search_events" => "Searched events" }.freeze
  TECHNIQUES = {
    "T1036.005" => "Match legitimate name", "T1053.005" => "Scheduled task", "T1059.001" => "PowerShell", "T1071.001" => "Web protocols",
    "T1078.004" => "Cloud accounts", "T1003.001" => "LSASS memory", "T1105" => "Ingress tool transfer", "T1114.003" => "Email forwarding rule",
    "T1204.002" => "Malicious file", "T1490" => "Inhibit system recovery", "T1528" => "Steal application access token", "T1564.008" => "Email hiding rules"
  }.freeze

  def severity_tag(severity)
    level = SecuritySignal::SEVERITIES.reverse.index(severity) + 1
    bars = safe_join(Array.new(4) { |i| tag.span(class: "h-2.5 w-1 rounded-xs #{i < level ? "bg-current" : "bg-line"}") })
    tag.span(class: "inline-flex items-center gap-2 #{SEVERITY_COLORS[severity]}") do
      tag.span(bars, class: "flex gap-0.5", "aria-hidden": true) + severity.capitalize
    end
  end

  def verdict_tag(verdict)
    return tag.span("None yet", class: "text-muted") unless verdict

    tag.span(verdict.capitalize, class: "font-medium #{VERDICT_COLORS[verdict]}")
  end

  def status_tag(investigation)
    label = STATUS_LABELS.fetch(investigation.status)
    return tag.span(label) unless investigation.active?

    tag.span(class: "inline-flex items-center gap-2") { tag.span(class: "working size-2 rounded-full bg-action", "aria-hidden": true) + label }
  end

  def ago(time)
    tag.time(short_duration(Time.current - time), datetime: time.iso8601, title: time.utc.strftime("%b %-d, %Y %H:%M:%S UTC"))
  end

  def short_duration(seconds)
    seconds = seconds.to_i
    return "#{[ seconds, 0 ].max}s" if seconds < 60
    return "#{seconds / 60}m" if seconds < 3600
    return "#{seconds / 3600}h #{seconds % 3600 / 60}m" if seconds < 86_400

    "#{seconds / 86_400}d"
  end

  def precise_duration(seconds)
    seconds = seconds.round
    seconds < 60 ? "#{seconds}s" : "#{seconds / 60}m #{seconds % 60}s"
  end

  def percent(ratio) = number_to_percentage(ratio * 100, precision: 0)

  def engine_label(provider) = provider == "claude" ? "Claude" : "Rules baseline"

  def technique_link(id)
    name = TECHNIQUES[id]
    link_to "#{id}#{" #{name}" if name}", "https://attack.mitre.org/techniques/#{id.tr(".", "/")}/", class: "link", target: "_blank", rel: "noopener noreferrer"
  end

  def nav_link(label, path)
    current = current_page?(path)
    link_to label, path, class: "border-b-2 py-3 #{current ? "border-action text-ink" : "border-transparent text-muted hover:text-ink"}", "aria-current": ("page" if current)
  end

  # Nests processes under their parents. Rows arrive in time order, so a parent
  # is the closest earlier process with the parent's name.
  ProcessNode = Struct.new(:event, :children)

  def process_forest(events)
    nodes = events.select { |event| event.kind == "process" }.map { |event| ProcessNode.new(event, []) }
    nodes.each_with_index.reject do |node, index|
      parent = nodes.first(index).reverse.find { |other| other.event.payload["name"] == node.event.payload["parent"] }
      parent&.children&.push(node)
      parent
    end.map(&:first)
  end
end
