threads_count = ENV.fetch("RAILS_MAX_THREADS", 5)
threads threads_count, threads_count
port ENV.fetch("PORT", 3000)
plugin :tmp_restart
pidfile ENV["PIDFILE"] if ENV["PIDFILE"]

# Small deployments can run Sidekiq inside the web process instead of paying for
# a second service. Use one Puma process with this, or run `bundle exec sidekiq`.
if ENV["EMBED_SIDEKIQ"] == "true"
  sidekiq = nil
  after_booted do
    sidekiq = Sidekiq.configure_embed do |config|
      config.concurrency = 3
      config.queues = %w[default]
    end
    sidekiq.run
  end
  at_exit { sidekiq&.stop }
end
