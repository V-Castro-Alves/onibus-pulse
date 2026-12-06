# frozen_string_literal: true

require "test_helper"

class RoutesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @grouped_payload = [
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
    ]
  end

  test "GET / renders HTML route list and supports search filtering" do
    stub_request(:get, "https://onibus.info/api/routes/group")
      .to_return(status: 200, body: @grouped_payload.to_json)

    get root_path
    assert_response :success
    assert_select ".route-card", 2
    assert_select ".route-id", "0100"
    assert_select ".route-id", "0800"

    get root_path(q: "airport")
    assert_response :success
    assert_select ".route-card", 1
    assert_select ".route-id", "0100"
  end

  test "GET / renders graceful error when upstream is unavailable" do
    stub_request(:get, "https://onibus.info/api/routes/group")
      .to_return(status: 503, body: "Down")

    get root_path
    assert_response :success
    assert_select ".state-message.error"
  end

  test "GET /routes.json returns grouped routes" do
    stub_request(:get, "https://onibus.info/api/routes/group")
      .to_return(status: 200, body: @grouped_payload.to_json)

    get routes_path(format: :json)
    assert_response :success
    body = JSON.parse(response.body)
    assert_equal 2, body.length
    assert_equal "Station A", body.first["station_name"]
  end

  test "GET /routes/list returns deduplicated flat routes" do
    stub_request(:get, "https://onibus.info/api/routes/group")
      .to_return(status: 200, body: @grouped_payload.to_json)

    get routes_list_path
    assert_response :success
    body = JSON.parse(response.body)
    assert_equal %w[0100 0800], body.map { |r| r["route_id"] }
  end

  test "GET /routes/:route_id renders directions in HTML and JSON" do
    stub_request(:get, "https://onibus.info/api/routetrips/0800")
      .to_return(
        status: 200,
        body: [ { trip_headsign: "Downtown", shape_id: "0800-0", direction_id: 0 } ].to_json
      )

    get route_path("0800")
    assert_response :success
    assert_select ".trip-headsign", "Downtown"

    get route_path("0800", format: :json)
    assert_response :success
    body = JSON.parse(response.body)
    assert_equal [ { "trip_headsign" => "Downtown", "shape_id" => "0800-0", "direction_id" => 0 } ], body
  end
end
