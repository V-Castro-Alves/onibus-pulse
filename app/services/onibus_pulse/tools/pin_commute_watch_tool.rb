# frozen_string_literal: true

module OnibusPulse
  module Tools
    class PinCommuteWatchTool < RubyLLM::Tool
      description "Pin a new commute watch so Onibus Pulse tracks a specific bus/stop around a target time and sends Web Push alerts."
      param :label, desc: "Friendly name for the commute (for example: 'Going to College')"
      param :route_id, desc: "Bus line ID (for example: '0041')"
      param :shape_id, desc: "Direction shape ID (for example: '0041-0')"
      param :stop_id, desc: "Stop ID (for example: '2553')"
      param :target_time, desc: "Target arrival time in 24-hour HH:MM format (for example: '07:30')"
      param :stop_name, desc: "Human-readable stop name", required: false
      param :direction_headsign, desc: "Direction headsign", required: false
      param :days_of_week, desc: "Comma-separated ISO weekday numbers 1(Mon)..7(Sun), default '1,2,3,4,5'", required: false
      param :notify_before_minutes, desc: "Minutes before arrival to send alert (1..60, default 15)", required: false
      param :window_minutes, desc: "Watch window in +/- minutes around target_time (5..120, default 30)", required: false

      def execute(
        label:,
        route_id:,
        shape_id:,
        stop_id:,
        target_time:,
        stop_name: nil,
        direction_headsign: nil,
        days_of_week: "1,2,3,4,5",
        notify_before_minutes: 15,
        window_minutes: 30
      )
        watch = CommuteWatch.new(
          label: label,
          route_id: route_id,
          shape_id: shape_id,
          stop_id: stop_id,
          stop_name: stop_name,
          direction_headsign: direction_headsign,
          target_time: target_time,
          days_of_week: days_of_week.presence || "1,2,3,4,5",
          notify_before_minutes: (notify_before_minutes || 15).to_i,
          window_minutes: (window_minutes || 30).to_i,
          active: true
        )

        if watch.save
          {
            status: "created",
            id: watch.id,
            label: watch.label,
            route_id: watch.route_id,
            stop_name: watch.stop_name || watch.stop_id,
            target_time: watch.target_time,
            days: watch.days_summary
          }
        else
          { status: "error", errors: watch.errors.full_messages }
        end
      end
    end
  end
end
