# frozen_string_literal: true

module OnibusPulse
  module Tools
    class UpdateCommuteWatchTool < RubyLLM::Tool
      description "Update, pause, or resume one of the user's pinned commutes (CommuteWatch) by its ID."
      parameters do
        integer :id, description: "ID of the CommuteWatch to update (from ListCommuteWatchesTool)"
        string :label, description: "New friendly name for the commute", required: false
        string :target_time, description: "New target arrival time in 24-hour HH:MM format", required: false
        string :days_of_week, description: "Comma-separated ISO weekday numbers 1(Mon)..7(Sun)", required: false
        integer :notify_before_minutes, description: "Minutes before arrival to send alert (1..60)", required: false
        integer :window_minutes, description: "Watch window in +/- minutes around target_time (5..120)", required: false
        boolean :active, description: "Set false to pause alerts or true to resume alerts", required: false
      end

      def initialize(user: nil)
        super()
        @user = user
      end

      def execute(
        id:,
        label: nil,
        target_time: nil,
        days_of_week: nil,
        notify_before_minutes: nil,
        window_minutes: nil,
        active: nil
      )
        return { status: "error", errors: [ "Sign in required to update commutes" ] } unless @user

        watch = @user.commute_watches.find_by(id: id)
        return { status: "error", errors: [ "Commute watch ##{id} not found" ] } unless watch

        attrs = {}
        attrs[:label] = label unless label.nil?
        attrs[:target_time] = target_time unless target_time.nil?
        attrs[:days_of_week] = days_of_week unless days_of_week.nil?
        attrs[:notify_before_minutes] = notify_before_minutes.to_i unless notify_before_minutes.nil?
        attrs[:window_minutes] = window_minutes.to_i unless window_minutes.nil?
        attrs[:active] = active unless active.nil?

        if watch.update(attrs)
          {
            status: "updated",
            id: watch.id,
            label: watch.label,
            route_id: watch.route_id,
            stop_name: watch.stop_name || watch.stop_id,
            target_time: watch.target_time,
            days: watch.days_summary,
            active: watch.active?
          }
        else
          { status: "error", errors: watch.errors.full_messages }
        end
      end
    end
  end
end
