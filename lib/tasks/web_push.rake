# frozen_string_literal: true

namespace :web_push do
  desc "Generate a new VAPID keypair for PWA Web Push notifications"
  task generate_keys: :environment do
    require "web_push"

    vapid_key = WebPush.generate_key
    puts "Add these to your .env or environment:"
    puts "VAPID_PUBLIC_KEY=#{vapid_key.public_key}"
    puts "VAPID_PRIVATE_KEY=#{vapid_key.private_key}"
    puts "VAPID_SUBJECT=mailto:admin@onibus-pulse.local"
  end

  desc "Show local PWA Web Push, Solid Queue, and CommuteWatch readiness status"
  task status: :environment do
    notifier = OnibusPulse::WebPushNotifier.new
    now = Time.current
    enabled_watches = CommuteWatch.enabled.to_a
    active_watches = enabled_watches.select { |watch| watch.active_at?(now) }

    puts "VAPID configured: #{notifier.configured? ? "yes" : "no (run bin/rails web_push:generate_keys)"}"
    puts "VAPID subject: #{ENV.fetch("VAPID_SUBJECT", "mailto:admin@onibus-pulse.local")}"
    puts "Solid Queue in Puma: #{ENV["SOLID_QUEUE_IN_PUMA"].present? ? "enabled" : "disabled"}"
    puts "Transit timezone: #{Rails.configuration.x.transit_time_zone}"
    puts "Push subscriptions: #{PushSubscription.count}"
    puts "Commute watches: #{enabled_watches.size} enabled (#{active_watches.size} active right now)"
  end

  desc "Run CheckCommuteWatchesJob immediately to verify proactive Web Push alerts locally"
  task check_watches: :environment do
    notifier = OnibusPulse::WebPushNotifier.new
    unless notifier.configured?
      puts "VAPID keys are not configured. Run `bin/rails web_push:generate_keys` and export them first."
      next
    end

    notified = CheckCommuteWatchesJob.perform_now(notifier:)
    puts "CheckCommuteWatchesJob finished: #{notified} commute watch(es) notified."
  end
end
