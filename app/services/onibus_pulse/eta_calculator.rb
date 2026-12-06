# frozen_string_literal: true

module OnibusPulse
  class EtaCalculator
    class StopNotFoundError < StandardError; end

    ACTIVE_TRIP_STATUSES = %w[LIVE READY PREPREADY].freeze

    Eta = Data.define(
      :vehicle_prefix,
      :scheduled_arrival,
      :delay_seconds,
      :eta_time,
      :remaining_minutes,
      :status
    )

    def initialize(
      time_zone: Rails.configuration.x.transit_time_zone,
      clock: -> { Time.current }
    )
      @zone = ActiveSupport::TimeZone[time_zone] || ActiveSupport::TimeZone["UTC"]
      @clock = clock
    end

    def call(stop_times:, realtime_trips:, shape_id:, stop_id:, trip_schedules: {})
      target_stop = Array(stop_times).find { |stop| stop["stop_id"].to_s == stop_id.to_s }
      raise StopNotFoundError, "Stop #{stop_id} not found in shape #{shape_id}" unless target_stop

      now = @clock.call.in_time_zone(@zone)
      active_vehicles = Array(realtime_trips).select do |vehicle|
        vehicle["shape_id"].to_s == shape_id.to_s &&
          ACTIVE_TRIP_STATUSES.include?(vehicle["trip_status"].to_s)
      end

      scheduled_by_trip = Array(target_stop["times"]).each_with_object({}) do |entry, memo|
        memo[entry["trip_id"].to_s] = entry["arrival_time"]
      end

      etas_with_delta = active_vehicles.filter_map do |vehicle|
        trip_id = vehicle["trip_id"].to_s
        sched_str = scheduled_by_trip[trip_id] ||
                    arrival_time_from_trip_schedule(trip_schedules[trip_id], stop_id)
        next if sched_str.blank?

        build_eta(vehicle:, sched_str:, now:)
      end

      etas_with_delta.sort_by { |pair| pair[:remaining_seconds] }.map { |pair| pair[:eta] }
    end

    private

    def arrival_time_from_trip_schedule(entries, stop_id)
      entry = Array(entries).find { |s| s["stop_id"].to_s == stop_id.to_s }
      entry&.dig("arrival_time")
    end

    def build_eta(vehicle:, sched_str:, now:)
      sched_time = parse_scheduled_time(sched_str, now)
      return nil unless sched_time

      raw_delay = vehicle["trip_delay"].to_i
      # Vehicles waiting at the terminal (READY/PREPREADY) report negative pre-departure
      # countdowns in trip_delay; clamp to 0 so scheduled departure is not shifted earlier.
      delay = vehicle["trip_status"].to_s == "LIVE" ? raw_delay : [ 0, raw_delay ].max
      eta_time = sched_time + delay.seconds
      remaining_seconds = (eta_time - now).to_f
      remaining_minutes = [ 0, (remaining_seconds / 60.0).floor ].max
      status = remaining_seconds.negative? ? "Arrived" : "#{remaining_minutes}m"

      {
        remaining_seconds: remaining_seconds,
        eta: Eta.new(
          vehicle_prefix: vehicle["vehicle_prefix"].to_s,
          scheduled_arrival: sched_str.to_s,
          delay_seconds: delay,
          eta_time: eta_time.strftime("%H:%M:%S"),
          remaining_minutes: remaining_minutes,
          status: status
        )
      }
    end

    def parse_scheduled_time(time_str, now)
      match = /\A(\d{1,2}):(\d{2}):(\d{2})\z/.match(time_str.to_s.strip)
      return nil unless match

      hours = match[1].to_i
      minutes = match[2].to_i
      seconds = match[3].to_i
      return nil if minutes >= 60 || seconds >= 60

      # Handle GTFS after-midnight notation (e.g. "24:15:00" or "25:05:00")
      day_offset, normalized_hour = hours.divmod(24)
      candidate = @zone.local(now.year, now.month, now.day, normalized_hour, minutes, seconds) + day_offset.days

      # Resolve midnight rollover when using standard 00:00..23:59 notation
      if day_offset.zero?
        if candidate < now - 12.hours
          candidate += 1.day
        elsif candidate > now + 12.hours
          candidate -= 1.day
        end
      end

      candidate
    end
  end
end
