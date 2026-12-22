class EvalRun < ApplicationRecord
  def total = results.size
  def correct = results.count { |r| r["correct"] }
  def accuracy = ratio(correct, total)

  # The costliest error: a real threat waved through as benign.
  def false_benign = threats.count { |r| r["actual"] == "benign" }
  def threats = results.select { |r| %w[malicious suspicious].include?(r["expected"]) }
  def false_benign_rate = ratio(false_benign, threats.size)

  def missed_auto_closes = threats.count { |r| r["status"] == "closed" }

  def auto_close_rate
    benign = results.select { |r| r["expected"] == "benign" }
    ratio(benign.count { |r| r["status"] == "closed" }, benign.size)
  end

  def valid_output_rate = ratio(results.count { |r| r["reason"] != "invalid_output" && r["reason"] != "agent_failed" }, total)
  def cost = results.sum { |r| r["cost_usd"].to_f }
  def median_ms = results.map { |r| r["duration_ms"] }.sort[total / 2]
  def failures = results.reject { |r| r["correct"] }

  private
    def ratio(part, whole) = whole.zero? ? 0.0 : part.fdiv(whole)
end
