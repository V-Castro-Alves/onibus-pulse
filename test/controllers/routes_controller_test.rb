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

  test "GET / renders focused editorial home without dumping full route directory" do
    get root_path
    assert_response :success
    assert_select ".editorial-home"
    assert_select ".brand-wordmark", "ONIBUS PULSE"
    assert_select ".pwa-tabbar .pwa-tab", 3
    assert_select ".account-popover .theme-segmented .theme-seg-btn", 3
    assert_select ".editorial-search-trigger[href='/routes']"
    assert_select ".route-card", 0
  end

  test "GET /routes renders dedicated lines explorer and supports search filtering" do
    stub_request(:get, "https://onibus.info/api/routes/group")
      .to_return(status: 200, body: @grouped_payload.to_json)

    get routes_path
    assert_response :success
    assert_select ".explore-page"
    assert_select ".routes-scroll-area .route-card", 2
    assert_select ".route-id", "0100"
    assert_select ".route-id", "0800"

    get routes_path(q: "airport")
    assert_response :success
    assert_select ".route-card", 1
    assert_select ".route-id", "0100"
    assert_select ".routes-list[data-routes-count='1']"
    assert_select "button[data-search-target='clearButton']"
    assert_select "span[data-search-target='count']", "1"

    get root_path(q: "airport")
    assert_redirected_to routes_path(q: "airport")
  end

  test "GET / unifies hero commute without duplication and keeps push alerts in account menu" do
    user = create_user
    sign_in_as(user)
    user.commute_watches.create!(
      label: "Morning College",
      route_id: "0100",
      shape_id: "0100-0",
      stop_id: "1001",
      target_time: "07:30",
      days_of_week: "1,2,3,4,5",
      active: true
    )
    user.commute_watches.create!(
      label: "Evening Return",
      route_id: "0800",
      shape_id: "0800-0",
      stop_id: "2002",
      target_time: "18:15",
      days_of_week: "1,2,3,4,5",
      active: true
    )

    get root_path
    assert_response :success
    # Hero watch appears once in spotlight, second watch appears once in ruled table
    assert_select ".hero-spotlight .hero-label", "Morning College"
    assert_select ".commutes-scroll .editorial-row", 1
    assert_select ".commutes-scroll .pinned-label", "Evening Return"
    # Push alerts live in account settings popover; inline prompt starts hidden until JS checks subscription
    assert_select ".push-banner", 0
    assert_select ".push-prompt-card[hidden]", 1
    assert_select ".account-popover [data-controller='push-notifications']", 1
    # Hero overflow menu holds edit/pause/remove cleanly
    assert_select ".hero-spotlight details.overflow-menu", 1
    # Auto-refresh polling wired to hero spotlight
    assert_select ".hero-spotlight[data-controller='eta-poll']"
    # Full route list is moved to /routes instead of cluttering Home
    assert_select ".route-card", 0

    # Switching spotlight via watch_id swaps the featured commute in commutes_panel
    evening = user.commute_watches.find_by!(label: "Evening Return")
    get root_path(watch_id: evening.id)
    assert_response :success
    assert_select ".hero-spotlight .hero-label", "Evening Return"
    assert_select ".commutes-scroll .pinned-label", "Morning College"
  end

  test "GET /routes renders graceful error when upstream is unavailable" do
    stub_request(:get, "https://onibus.info/api/routes/group")
      .to_return(status: 503, body: "Down")

    get routes_path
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
