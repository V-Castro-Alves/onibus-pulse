# frozen_string_literal: true

class CheckCommuteWatchesJob < ApplicationJob
  queue_as :default

  SIGNIFICANT_DELAY_CHANGE_SECONDS = 180

  def perform(
    now: Time.current,
    transit_service: OnibusPulse::TransitService.new,
    notifier: OnibusPulse::WebPushNotifier.new
  )
    return 0 unless notifier.configured?

    notified_count = 0
    zone = ActiveSupport::TimeZone[Rails.configuration.x.transit_time_zone] || ActiveSupport::TimeZone["UTC"]

    CommuteWatch.enabled.includes(user: :push_subscriptions).find_each do |watch|
      next unless watch.active_at?(now)

      subscriptions = watch.user&.push_subscriptions&.to_a
      next if subscriptions.blank?

      result = transit_service.stop_etas(
        route_id: watch.route_id,
        shape_id: watch.shape_id,
        stop_id: watch.stop_id
      )
      next unless result.status == :ok

      eta = watch.matching_eta(result.etas, now:)
      next unless should_notify?(watch, eta, now, zone)

      delivered = notifier.broadcast(
        title: "#{watch.label} — Linha #{watch.route_id}",
        body: build_notification_body(watch, eta),
        path: Rails.application.routes.url_helpers.eta_path(
          watch.route_id,
          watch.shape_id,
          watch.stop_id,
          stop_name: watch.stop_name,
          direction_headsign: watch.direction_headsign
        ),
        tag: "commute-watch-#{watch.id}",
        subscriptions: subscriptions
      )

      if delivered.positive?
        watch.update!(
          last_notified_trip_id: trip_notification_key(eta, now, zone),
          last_notified_delay_seconds: eta.delay_seconds,
          last_notified_at: now
        )
        notified_count += 1
      end
    end

    notified_count
  end

  private

  def should_notify?(watch, eta, now, zone)
    return false unless eta
    return false if eta.status == "Arrived"
    return false if eta.remaining_minutes > watch.notify_before_minutes

    key = trip_notification_key(eta, now, zone)
    return true if watch.last_notified_trip_id != key

    previous_delay = watch.last_notified_delay_seconds.to_i
    (eta.delay_seconds - previous_delay).abs >= SIGNIFICANT_DELAY_CHANGE_SECONDS
  end

  def trip_notification_key(eta, now, zone)
    "#{eta.vehicle_prefix}@#{eta.scheduled_arrival}@#{now.in_time_zone(zone).to_date}"
  end

  def build_notification_body(watch, eta)
    stop_label = watch.stop_name.presence || "ponto #{watch.stop_id}"
    delay_note = if eta.delay_seconds >= 60
      ", +#{eta.delay_seconds / 60} min de atraso"
    else
      ", no horário"
    end

    "Ônibus ##{eta.vehicle_prefix} a #{eta.remaining_minutes} min de #{stop_label} (previsão #{eta.eta_time}#{delay_note})."
  end
end
