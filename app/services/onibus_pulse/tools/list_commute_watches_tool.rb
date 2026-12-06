# frozen_string_literal: true

module OnibusPulse
  module Tools
    class ListCommuteWatchesTool < RubyLLM::Tool
      description "List the user's pinned commutes (CommuteWatch) including route, stop, target time, days, and active status."

      def initialize(user: nil)
        super()
        @user = user
      end

      def execute
        scope = @user ? @user.commute_watches.ordered : CommuteWatch.none
        watches = scope.map do |watch|
          {
            id: watch.id,
            label: watch.label,
            route_id: watch.route_id,
            shape_id: watch.shape_id,
            direction_headsign: watch.direction_headsign,
            stop_id: watch.stop_id,
            stop_name: watch.stop_name,
            target_time: watch.target_time,
            days: watch.days_summary,
            window_minutes: watch.window_minutes,
            notify_before_minutes: watch.notify_before_minutes,
            active: watch.active?
          }
        end

        { count: watches.size, watches: watches }
      end
    end
  end
end
