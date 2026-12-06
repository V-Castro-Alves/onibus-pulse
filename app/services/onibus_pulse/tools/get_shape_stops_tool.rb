# frozen_string_literal: true

module OnibusPulse
  module Tools
    class GetShapeStopsTool < RubyLLM::Tool
      description "List or search ordered bus stops along a specific direction (shape_id)."
      param :shape_id, desc: "Direction shape ID (for example: '0041-0')"
      param :query, desc: "Optional stop name filter (for example: 'Blumenau' or 'Terminal Norte')", required: false

      def initialize(transit_service: OnibusPulse::TransitService.new)
        super()
        @transit_service = transit_service
      end

      def execute(shape_id:, query: nil)
        stops = @transit_service.shape_stops(shape_id)
        if query.present?
          term = query.to_s.strip.downcase
          stops = stops.select { |s| s[:stop_name].downcase.include?(term) }
        end

        {
          shape_id: shape_id.to_s,
          total_matches: stops.size,
          stops: stops.first(30)
        }
      rescue OnibusPulse::UpstreamError => e
        { error: e.message }
      end
    end
  end
end
