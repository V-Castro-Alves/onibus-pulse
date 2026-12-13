# frozen_string_literal: true

require "test_helper"

class ShapesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @stops_payload = [
      { stop_id: "ST2", stop_name: "Second Ave", stop_order: 2, stop_lat: -23.56, stop_lon: -46.64 },
      { stop_id: "ST1", stop_name: "Main St", stop_order: 1, stop_lat: -23.55, stop_lon: -46.63 }
    ]
  end

  test "GET /routes/:route_id/shapes/:shape_id renders ordered stops timeline" do
    stub_request(:get, "https://onibus.info/api/shapestops/0800-0")
      .to_return(status: 200, body: @stops_payload.to_json)

    get route_shape_path("0800", "0800-0")
    assert_response :success
    assert_select ".stop-list-screen[data-controller='stops-map']"
    assert_select ".stops-map-canvas[data-stops-map-target='canvas']"
    assert_select "input[data-stops-map-target='filterInput']"
    assert_select "span[data-stops-map-target='stopCount']", "2"
    assert_select ".stop-name" do |elements|
      assert_equal [ "Main St", "Second Ave" ], elements.map(&:text)
    end
  end

  test "GET /stops/:shape_id returns sorted JSON stops" do
    stub_request(:get, "https://onibus.info/api/shapestops/0800-0")
      .to_return(status: 200, body: @stops_payload.to_json)

    get shape_stops_path("0800-0")
    assert_response :success
    body = JSON.parse(response.body)
    assert_equal %w[ST1 ST2], body.map { |s| s["stop_id"] }
    assert_equal(-23.55, body.first["lat"])
    assert_equal(-46.63, body.first["lon"])
  end

  test "GET /routes/:route_id/shapes/:shape_id renders graceful error when upstream fails" do
    stub_request(:get, "https://onibus.info/api/shapestops/0800-err")
      .to_return(status: 503, body: "Down")

    get route_shape_path("0800", "0800-err")
    assert_response :success
    assert_select ".state-message.error"
  end

  test "GET /stops/:shape_id returns 404 when empty and 502 on upstream failure" do
    stub_request(:get, "https://onibus.info/api/shapestops/0800-empty")
      .to_return(status: 200, body: [].to_json)

    get shape_stops_path("0800-empty")
    assert_response :not_found

    stub_request(:get, "https://onibus.info/api/shapestops/0800-down")
      .to_return(status: 503, body: "Down")

    get shape_stops_path("0800-down")
    assert_response :bad_gateway
  end
end
