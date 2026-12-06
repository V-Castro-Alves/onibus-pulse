# frozen_string_literal: true

module OnibusPulse
  module Tools
    class SearchRoutesTool < RubyLLM::Tool
      description "Search bus routes by line number or route name. Returns up to 20 matching routes."
      parameters do
        string :query, description: "Line number or part of the route name (optional)", required: false
      end

      def initialize(transit_service: OnibusPulse::TransitService.new)
        super()
        @transit_service = transit_service
      end

      def execute(query: nil)
        routes = @transit_service.flat_routes(query: query)
        {
          total_matches: routes.size,
          routes: routes.first(20)
        }
      rescue OnibusPulse::UpstreamError => e
        { error: e.message }
      end
    end
  end
end
