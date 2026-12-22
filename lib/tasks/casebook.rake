namespace :evals do
  desc "Score an engine on the labeled cases: bin/rails 'evals:run[claude]' (costs money) or [baseline]"
  task :run, [ :provider ] => :environment do |_, args|
    run = Evals.run!(args[:provider] || "baseline")
    puts "#{run.model}: #{run.correct}/#{run.total} correct, #{run.false_benign} threats called benign, $#{run.cost.round(4)}"
    run.failures.each { |r| puts "  #{r["case"]}: expected #{r["expected"]}, got #{r["actual"] || r["reason"]}" }
  end
end

namespace :demo do
  desc "Delete all demo data and seed it again"
  task(reset: :environment) { Demo.reset! }
end

namespace :casebook do
  desc "Fail if the database role bypasses row-level security"
  task check_isolation: :environment do
    next if TenantScope.enforced?

    abort "The database role is a superuser or has BYPASSRLS, so tenant isolation would not apply. See \"Deploy\" in README.md."
  end
end
