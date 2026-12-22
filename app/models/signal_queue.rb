# The filtered, urgency-ordered list behind the home page.
class SignalQueue
  FILTERS = %w[view tenant severity source verdict].freeze
  VIEWS = {
    "open" => { label: "Open", statuses: %w[needs_review queued investigating] },
    "closed" => { label: "Closed by agent", statuses: %w[closed] },
    "resolved" => { label: "Resolved", statuses: %w[resolved] },
    "all" => { label: "All", statuses: Investigation::STATUSES }
  }.freeze
  LIMIT = 100

  URGENCY = Arel.sql(<<~SQL.squish)
    CASE investigations.status WHEN 'needs_review' THEN 0 WHEN 'investigating' THEN 1 WHEN 'queued' THEN 1 ELSE 2 END,
    CASE WHEN investigations.status = 'needs_review'
      THEN CASE signals.severity WHEN 'critical' THEN 0 WHEN 'high' THEN 1 WHEN 'medium' THEN 2 ELSE 3 END END,
    signals.detected_at DESC
  SQL

  attr_reader :filters

  def initialize(filters)
    @filters = filters.compact_blank
  end

  def view = VIEWS.key?(filters["view"]) ? filters["view"] : "open"

  def investigations
    @investigations ||= matching.where(status: VIEWS.dig(view, :statuses)).order(URGENCY).limit(LIMIT).to_a
  end

  def count(view_key)
    @counts ||= matching.reorder(nil).group(:status).count
    @counts.values_at(*VIEWS.dig(view_key, :statuses)).compact.sum
  end

  def filtered? = filters.except("view").any?

  def median_seconds_to_verdict
    Investigation.where.not(completed_at: nil).joins(:signal)
      .pick(Arel.sql("percentile_cont(0.5) WITHIN GROUP (ORDER BY EXTRACT(EPOCH FROM investigations.completed_at - signals.detected_at))"))
  end

  private
    def matching
      scope = Investigation.joins(:signal).includes(:tenant, signal: %i[host identity])
      scope = scope.where(tenant_id: filters["tenant"].to_i) if filters["tenant"]
      scope = scope.where(signals: { severity: filters["severity"] }) if filters["severity"]
      scope = scope.where(signals: { source: filters["source"] }) if filters["source"]
      scope = scope.where("COALESCE(investigations.final_verdict, investigations.verdict) = ?", filters["verdict"]) if filters["verdict"]
      scope
    end
end
