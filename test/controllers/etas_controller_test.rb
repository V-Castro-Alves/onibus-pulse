# frozen_string_literal: true

require "test_helper"

class EtasControllerTest < ActionDispatch::IntegrationTest
  test "GET /eta/:route_id/:shape_id/:stop_id renders live ETA cards and JSON" do
    travel_to ActiveSupport::TimeZone["America/Sao_Paulo"].local(2026, 6, 15, 12, 0, 0) do
      stub_request(:get, "https://onibus.info/api/stoptimes/shape/SH1")
        .to_return(
          status: 200,
          body: [ { stop_id: "ST1", times: [ { trip_id: "TR1", arrival_time: "12:05:00" } ] } ].to_json
        )
      stub_request(:get, "https://onibus.info/api/stoptrips/-0800")
        .to_return(
          status: 200,
          body: [
            { shape_id: "SH1", trip_status: "LIVE", trip_id: "TR1", trip_delay: 120, vehicle_prefix: "BUS1" }
          ].to_json
        )

      get eta_path("0800", "SH1", "ST1", return_to: "/")
      assert_response :success
      assert_select "turbo-frame#eta_results"
      assert_select "a.back-button[href='/']"
      assert_select ".eta-card.is-delayed"
      assert_select ".arrival-countdown.is-delayed"
      assert_select ".vehicle-id", "#BUS1"
      assert_select ".minutes", "7"
      assert_select ".status-badge.delayed", /2 min de atraso/

      get eta_path("0800", "SH1", "ST1", return_to: "//evil.example")
      assert_response :success
      assert_select "a.back-button[href='/routes/0800/shapes/SH1']"

      get eta_path("0800", "SH1", "ST1", format: :json)
      assert_response :success
      body = JSON.parse(response.body)
      assert_equal 1, body.length
      assert_equal "BUS1", body.first["vehicle_prefix"]
      assert_equal 7, body.first["remaining_minutes"]
      assert_equal "12:07:00", body.first["eta_time"]
    end
  end

  test "GET /eta renders explicit unavailable state on upstream failure" do
    stub_request(:get, "https://onibus.info/api/stoptimes/shape/SH1")
      .to_return(status: 500, body: "Error")

    get eta_path("0800", "SH1", "ST1")
    assert_response :success
    assert_select ".state-message.error"

    get eta_path("0800", "SH1", "ST1", format: :json)
    assert_response :bad_gateway
  end

  test "GET /eta renders empty state when no live vehicles are running" do
    stub_request(:get, "https://onibus.info/api/stoptimes/shape/SH1")
      .to_return(status: 200, body: [ { stop_id: "ST1", times: [] } ].to_json)
    stub_request(:get, "https://onibus.info/api/stoptrips/-0800")
      .to_return(status: 200, body: [].to_json)

    get eta_path("0800", "SH1", "ST1")
    assert_response :success
    assert_select ".state-message", /Nenhum veículo ativo encontrado/

    get eta_path("0800", "SH1", "ST1", format: :json)
    assert_response :success
    assert_equal [], JSON.parse(response.body)
  end
end
