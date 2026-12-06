# frozen_string_literal: true

module OnibusPulse
  module Tools
    class GetRouteDirectionsTool < RubyLLM::Tool
      description "Get available directions (shapes and headsigns) for a specific bus route ID."
      parameters do
        string :route_id, description: "Bus line ID (for example: '0041' or '0130')"
      end

      def initialize(transit_service: OnibusPulse::TransitService.new)
        super()
        @transit_service = transit_service
      end

      def execute(route_id:)
        directions = @transit_service.route_directions(route_id)
        {
          route_id: route_id.to_s,
          directions: directions
        }
      rescue OnibusPulse::UpstreamError => e
        { error: e.message }
      end
    end
  end
end
