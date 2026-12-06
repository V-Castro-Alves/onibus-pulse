# frozen_string_literal: true

require "test_helper"

module OnibusPulse
  class ClientTest < ActiveSupport::TestCase
    test "fetches and parses JSON from upstream endpoints" do
      stub_request(:get, "https://onibus.info/api/routes/group")
        .with(headers: { "Referer" => "https://onibus.info/linhas" })
        .to_return(
          status: 200,
          body: [ { station_name: "Central", routes: [] } ].to_json,
          headers: { "Content-Type" => "application/json" }
        )

      client = Client.new(cookie_refresher: -> { "session=abc" })
      result = client.all_routes

      assert_equal 1, result.length
      assert_equal "Central", result.first["station_name"]
    end

    test "refreshes cookies and retries once on 403" do
      stub_request(:get, "https://onibus.info/api/routetrips/0800")
        .to_return(status: 403, body: "Forbidden")
        .then
        .to_return(
          status: 200,
          body: [ { trip_headsign: "Downtown", shape_id: "0800-0", direction_id: 0 } ].to_json
        )

      refreshed = false
      client = Client.new(cookie_refresher: -> {
        refreshed = true
        "cf_clearance=fresh_cookie"
      })

      result = client.route_trips("0800")

      assert refreshed
      assert_equal "0800-0", result.first["shape_id"]
      assert_requested(:get, "https://onibus.info/api/routetrips/0800",
        headers: { "Cookie" => "cf_clearance=fresh_cookie" }, times: 1)
    end

    test "raises UpstreamError on server failure" do
      stub_request(:get, "https://onibus.info/api/shapestops/0800-0")
        .to_return(status: 502, body: "Bad Gateway")

      client = Client.new(cookie_refresher: -> { nil })

      assert_raises(UpstreamError) do
        client.shape_stops("0800-0")
      end
    end

    test "raises UpstreamError on timeout" do
      stub_request(:get, "https://onibus.info/api/stoptrips/-0800").to_timeout

      client = Client.new(cookie_refresher: -> { nil })

      assert_raises(UpstreamError) do
        client.realtime_trips("0800")
      end
    end
  end
end
