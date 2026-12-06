# frozen_string_literal: true

module OnibusPulse
  module Tools
    class PinCommuteWatchTool < RubyLLM::Tool
      description "Pin a new commute watch so Onibus Pulse tracks a specific bus/stop around a target time and sends Web Push alerts."
      parameters do
        string :label, description: "Friendly name for the commute (for example: 'Going to College')"
        string :route_id, description: "Bus line ID (for example: '0041')"
        string :shape_id, description: "Direction shape ID (for example: '0041-0')"
        string :stop_id, description: "Stop ID (for example: '2553')"
        string :target_time, description: "Target arrival time in 24-hour HH:MM format (for example: '07:30')"
        string :stop_name, description: "Human-readable stop name", required: false
        string :direction_headsign, description: "Direction headsign", required: false
        string :days_of_week, description: "Comma-separated ISO weekday numbers 1(Mon)..7(Sun), default '1,2,3,4,5'", required: false
        integer :notify_before_minutes, description: "Minutes before arrival to send alert (1..60, default 15)", required: false
        integer :window_minutes, description: "Watch window in +/- minutes around target_time (5..120, default 30)", required: false
      end

      def initialize(user: nil)
        super()
        @user = user
      end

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
        return { status: "error", errors: [ "Sign in required to pin commutes" ] } unless @user

        watch = @user.commute_watches.new(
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
