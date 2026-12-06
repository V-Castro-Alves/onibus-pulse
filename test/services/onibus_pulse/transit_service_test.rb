# frozen_string_literal: true

require "test_helper"

module OnibusPulse
  class TransitServiceTest < ActiveSupport::TestCase
    test "deduplicates, sorts, and filters flat routes" do
      stub_request(:get, "https://onibus.info/api/routes/group")
        .to_return(
          status: 200,
          body: [
            {
              station_name: "Station A",
              routes: [
                { route_id: "0800", route_long_name: "Downtown Express", station_name: "Station A", service_id: [ "S1" ] },
                { route_id: "0100", route_long_name: "Airport Loop", station_name: "Station A", service_id: [ "S1" ] }
              ]
            },
            {
              station_name: "Station B",
              routes: [
                { route_id: "0800", route_long_name: "Downtown Express", station_name: "Station B", service_id: [ "S1" ] }
              ]
            }
          ].to_json
        )

      service = TransitService.new(client: Client.new(cookie_refresher: -> { nil }))

      all = service.flat_routes
      assert_equal %w[0100 0800], all.map { |r| r[:route_id] }

      filtered = service.flat_routes(query: "downtown")
      assert_equal %w[0800], filtered.map { |r| r[:route_id] }
    end

    test "returns unavailable result when upstream fails" do
      stub_request(:get, "https://onibus.info/api/stoptimes/shape/SH1")
        .to_return(status: 503, body: "Service Unavailable")

      service = TransitService.new(client: Client.new(cookie_refresher: -> { nil }))
      result = service.stop_etas(route_id: "0800", shape_id: "SH1", stop_id: "ST1")

      assert_equal :unavailable, result.status
      assert_empty result.etas
      assert_not_nil result.error
    end

    test "returns empty result when no live vehicles are active" do
      stub_request(:get, "https://onibus.info/api/stoptimes/shape/SH1")
        .to_return(status: 200, body: [ { stop_id: "ST1", times: [] } ].to_json)
      stub_request(:get, "https://onibus.info/api/stoptrips/-0800")
        .to_return(status: 200, body: [].to_json)

      service = TransitService.new(client: Client.new(cookie_refresher: -> { nil }))
      result = service.stop_etas(route_id: "0800", shape_id: "SH1", stop_id: "ST1")

      assert_equal :empty, result.status
      assert_empty result.etas
      assert_nil result.error
    end
  end
end
