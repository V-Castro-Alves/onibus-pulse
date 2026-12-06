# frozen_string_literal: true

module OnibusPulse
  module Tools
    class GetStopEtasTool < RubyLLM::Tool
      description "Get live real-time bus arrival ETAs for a specific route, direction shape, and stop."
      parameters do
        string :route_id, description: "Bus line ID (for example: '0041')"
        string :shape_id, description: "Direction shape ID (for example: '0041-0')"
        string :stop_id, description: "Stop ID (for example: '2553')"
      end

      def initialize(transit_service: OnibusPulse::TransitService.new)
        super()
        @transit_service = transit_service
      end

      def execute(route_id:, shape_id:, stop_id:)
        result = @transit_service.stop_etas(route_id:, shape_id:, stop_id:)
        zone = ActiveSupport::TimeZone[Rails.configuration.x.transit_time_zone] || ActiveSupport::TimeZone["UTC"]

        {
          status: result.status.to_s,
          checked_at: result.fetched_at.in_time_zone(zone).strftime("%Y-%m-%d %H:%M:%S %Z"),
          error: result.error,
          etas: result.etas.map(&:to_h)
        }
      end
    end
  end
end
