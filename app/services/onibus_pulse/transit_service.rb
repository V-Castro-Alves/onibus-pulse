# frozen_string_literal: true

module OnibusPulse
  class TransitService
    EtaResult = Data.define(:status, :etas, :fetched_at, :error)

    STATIC_CACHE_TTL = 5.minutes

    def self.default_client
      @default_client ||= Client.new
    end

    def initialize(client: self.class.default_client, eta_calculator: EtaCalculator.new, cache: Rails.cache)
      @client = client
      @eta_calculator = eta_calculator
      @cache = cache
    end

    def grouped_routes
      @cache.fetch("onibus_pulse/routes/grouped", expires_in: STATIC_CACHE_TTL) do
        Array(@client.all_routes)
      end
    end

    def flat_routes(query: nil)
      seen = {}
      routes = []

      grouped_routes.each do |station|
        Array(station["routes"]).each do |route|
          route_id = route["route_id"].to_s
          next if route_id.blank? || seen[route_id]

          seen[route_id] = true
          routes << {
            route_id: route_id,
            route_long_name: route["route_long_name"].to_s,
            station_name: route["station_name"].to_s,
            service_id: Array(route["service_id"])
          }
        end
      end

      routes.sort_by! { |r| r[:route_id] }

      if query.present?
        term = query.to_s.strip.downcase
        routes.select! do |r|
          r[:route_id].downcase.include?(term) || r[:route_long_name].downcase.include?(term)
        end
      end

      routes
    end

    def route_directions(route_id)
      data = @cache.fetch("onibus_pulse/routes/#{route_id}/trips", expires_in: STATIC_CACHE_TTL) do
        @client.route_trips(route_id)
      end

      Array(data).map do |trip|
        {
          trip_headsign: trip["trip_headsign"].to_s,
          shape_id: trip["shape_id"].to_s,
          direction_id: trip["direction_id"].to_i
        }
      end
    end

    def shape_stops(shape_id)
      data = @cache.fetch("onibus_pulse/shapes/#{shape_id}/stops", expires_in: STATIC_CACHE_TTL) do
        @client.shape_stops(shape_id)
      end

      Array(data).map do |stop|
        {
          stop_id: stop["stop_id"].to_s,
          stop_name: stop["stop_name"].to_s,
          stop_order: stop["stop_order"].to_i,
          lat: stop["stop_lat"].to_f,
          lon: stop["stop_lon"].to_f
        }
      end.sort_by { |s| s[:stop_order] }
    end

    def stop_etas(route_id:, shape_id:, stop_id:)
      fetched_at = Time.current

      stop_times = @cache.fetch("onibus_pulse/shapes/#{shape_id}/stop_times", expires_in: STATIC_CACHE_TTL) do
        @client.stop_times(shape_id)
      end

      if stop_times.blank?
        return EtaResult.new(status: :not_found, etas: [], fetched_at:, error: "Scheduled times not found for this shape")
      end

      realtime_trips = @client.realtime_trips(route_id)
      trip_schedules = fetch_missing_trip_schedules(
        stop_times: stop_times,
        realtime_trips: realtime_trips,
        shape_id: shape_id,
        stop_id: stop_id
      )

      etas = @eta_calculator.call(
        stop_times: stop_times,
        realtime_trips: realtime_trips,
        shape_id: shape_id,
        stop_id: stop_id,
        trip_schedules: trip_schedules
      )

      status = etas.empty? ? :empty : :ok
      EtaResult.new(status:, etas:, fetched_at:, error: nil)
    rescue EtaCalculator::StopNotFoundError => e
      EtaResult.new(status: :not_found, etas: [], fetched_at:, error: e.message)
    rescue UpstreamError => e
      EtaResult.new(status: :unavailable, etas: [], fetched_at:, error: e.message)
    end

    private

    def fetch_missing_trip_schedules(stop_times:, realtime_trips:, shape_id:, stop_id:)
      target_stop = Array(stop_times).find { |stop| stop["stop_id"].to_s == stop_id.to_s }
      return {} unless target_stop

      known_trip_ids = Array(target_stop["times"]).map { |entry| entry["trip_id"].to_s }
      missing_trip_ids = Array(realtime_trips).filter_map do |vehicle|
        next unless vehicle["shape_id"].to_s == shape_id.to_s
        next unless EtaCalculator::ACTIVE_TRIP_STATUSES.include?(vehicle["trip_status"].to_s)

        trip_id = vehicle["trip_id"].to_s
        trip_id unless trip_id.blank? || known_trip_ids.include?(trip_id)
      end.uniq

      missing_trip_ids.each_with_object({}) do |trip_id, schedules|
        schedules[trip_id] = @cache.fetch("onibus_pulse/trips/#{trip_id}/stop_times", expires_in: STATIC_CACHE_TTL) do
          Array(@client.trip_stop_times(trip_id))
        end
      end
    end
  end
end
