# frozen_string_literal: true

require "test_helper"

module OnibusPulse
  class ToolsTest < ActiveSupport::TestCase
    setup do
      @client = Client.new(cookie_refresher: -> { nil })
      @service = TransitService.new(client: @client)
    end

    test "SearchRoutesTool searches and caps routes" do
      stub_request(:get, "https://onibus.info/api/routes/group")
        .to_return(
          status: 200,
          body: [
            {
              station_name: "Terminal Norte",
              routes: [
                { route_id: "0041", route_long_name: "Norte / Centro", station_name: "Terminal Norte", service_id: [ "DU" ] },
                { route_id: "0130", route_long_name: "Norte / Iririú", station_name: "Terminal Norte", service_id: [ "DU" ] }
              ]
            }
          ].to_json
        )

      tool = Tools::SearchRoutesTool.new(transit_service: @service)
      result = tool.execute(query: "centro")

      assert_equal 1, result[:total_matches]
      assert_equal "0041", result[:routes].first[:route_id]
    end

    test "GetRouteDirectionsTool returns route shapes" do
      stub_request(:get, "https://onibus.info/api/routetrips/0041")
        .to_return(
          status: 200,
          body: [ { trip_headsign: "Norte / Centro - Ida", shape_id: "0041-0", direction_id: 0 } ].to_json
        )

      tool = Tools::GetRouteDirectionsTool.new(transit_service: @service)
      result = tool.execute(route_id: "0041")

      assert_equal "0041", result[:route_id]
      assert_equal "0041-0", result[:directions].first[:shape_id]
    end

    test "GetShapeStopsTool filters stops by query" do
      stub_request(:get, "https://onibus.info/api/shapestops/0041-0")
        .to_return(
          status: 200,
          body: [
            { stop_id: "2553", stop_name: "Terminal Norte", stop_order: 1, stop_lat: -26.2, stop_lon: -48.8 },
            { stop_id: "2259", stop_name: "Rua Blumenau, 2767", stop_order: 2, stop_lat: -26.2, stop_lon: -48.8 }
          ].to_json
        )

      tool = Tools::GetShapeStopsTool.new(transit_service: @service)
      result = tool.execute(shape_id: "0041-0", query: "blumenau")

      assert_equal 1, result[:total_matches]
      assert_equal "2259", result[:stops].first[:stop_id]
    end

    test "GetStopEtasTool returns structured live ETA result" do
      travel_to ActiveSupport::TimeZone["America/Sao_Paulo"].local(2026, 6, 15, 13, 50, 0) do
        stub_request(:get, "https://onibus.info/api/stoptimes/shape/0041-0")
          .to_return(
            status: 200,
            body: [ { stop_id: "2553", times: [ { trip_id: "T1", arrival_time: "13:55:00" } ] } ].to_json
          )
        stub_request(:get, "https://onibus.info/api/stoptrips/-0041")
          .to_return(
            status: 200,
            body: [ { shape_id: "0041-0", trip_status: "LIVE", trip_id: "T1", trip_delay: 60, vehicle_prefix: "2601" } ].to_json
          )

        tool = Tools::GetStopEtasTool.new(transit_service: @service)
        result = tool.execute(route_id: "0041", shape_id: "0041-0", stop_id: "2553")

        assert_equal "ok", result[:status]
        assert_equal "2601", result[:etas].first[:vehicle_prefix]
        assert_equal 6, result[:etas].first[:remaining_minutes]
      end
    end

    test "PinCommuteWatchTool creates a watch and ListCommuteWatchesTool returns it" do
      user = create_user
      pin_tool = Tools::PinCommuteWatchTool.new(user: user)
      created = pin_tool.execute(
        label: "Going to College",
        route_id: "0041",
        shape_id: "0041-0",
        stop_id: "2553",
        stop_name: "Terminal Norte",
        target_time: "07:30",
        days_of_week: "1,2,3,4,5"
      )

      assert_equal "created", created[:status]
      assert_equal "Dias úteis", created[:days]

      list_tool = Tools::ListCommuteWatchesTool.new(user: user)
      listed = list_tool.execute
      assert_equal 1, listed[:count]
      assert_equal "Going to College", listed[:watches].first[:label]
    end

    test "PinCommuteWatchTool returns errors when unauthenticated or invalid" do
      guest_result = Tools::PinCommuteWatchTool.new(user: nil).execute(
        label: "College", route_id: "0041", shape_id: "0041-0", stop_id: "2553", target_time: "07:30"
      )
      assert_equal "error", guest_result[:status]

      user = create_user(email: "invalid_tool@example.com")
      invalid_result = Tools::PinCommuteWatchTool.new(user: user).execute(
        label: "", route_id: "0041", shape_id: "0041-0", stop_id: "2553", target_time: "bad"
      )
      assert_equal "error", invalid_result[:status]
      assert_not_empty invalid_result[:errors]
    end

    test "lookup tools return structured error hashes on UpstreamError" do
      stub_request(:get, "https://onibus.info/api/routes/group").to_return(status: 503)
      stub_request(:get, "https://onibus.info/api/routetrips/0041").to_return(status: 503)
      stub_request(:get, "https://onibus.info/api/shapestops/0041-0").to_return(status: 503)

      assert_includes Tools::SearchRoutesTool.new(transit_service: @service).execute(query: "0041")[:error], "503"
      assert_includes Tools::GetRouteDirectionsTool.new(transit_service: @service).execute(route_id: "0041")[:error], "503"
      assert_includes Tools::GetShapeStopsTool.new(transit_service: @service).execute(shape_id: "0041-0")[:error], "503"
    end

    test "UpdateCommuteWatchTool updates, pauses, and enforces ownership" do
      owner = create_user(email: "owner_update@example.com")
      other = create_user(email: "other_update@example.com")
      watch = owner.commute_watches.create!(
        label: "College",
        route_id: "0041",
        shape_id: "0041-0",
        stop_id: "2553",
        stop_name: "Terminal Norte",
        target_time: "07:30",
        days_of_week: "1,2,3,4,5"
      )

      guest = Tools::UpdateCommuteWatchTool.new(user: nil).execute(id: watch.id, active: false)
      assert_equal "error", guest[:status]

      not_owner = Tools::UpdateCommuteWatchTool.new(user: other).execute(id: watch.id, active: false)
      assert_equal "error", not_owner[:status]
      assert_includes not_owner[:errors].first, "not found"

      updated = Tools::UpdateCommuteWatchTool.new(user: owner).execute(
        id: watch.id,
        label: "Morning College",
        target_time: "07:45",
        days_of_week: "1,2,3,4,5,6",
        notify_before_minutes: 10,
        window_minutes: 20,
        active: false
      )
      assert_equal "updated", updated[:status]
      assert_equal "Morning College", updated[:label]
      assert_equal "07:45", updated[:target_time]
      assert_equal false, updated[:active]

      invalid = Tools::UpdateCommuteWatchTool.new(user: owner).execute(id: watch.id, target_time: "invalid")
      assert_equal "error", invalid[:status]
      assert_not_empty invalid[:errors]
    end

    test "DeleteCommuteWatchTool removes a watch and enforces ownership" do
      owner = create_user(email: "owner_delete@example.com")
      other = create_user(email: "other_delete@example.com")
      watch = owner.commute_watches.create!(
        label: "Work",
        route_id: "0041",
        shape_id: "0041-0",
        stop_id: "2553",
        target_time: "08:00"
      )

      guest = Tools::DeleteCommuteWatchTool.new(user: nil).execute(id: watch.id)
      assert_equal "error", guest[:status]

      not_owner = Tools::DeleteCommuteWatchTool.new(user: other).execute(id: watch.id)
      assert_equal "error", not_owner[:status]
      assert CommuteWatch.exists?(watch.id)

      deleted = Tools::DeleteCommuteWatchTool.new(user: owner).execute(id: watch.id)
      assert_equal "deleted", deleted[:status]
      assert_equal "Work", deleted[:label]
      assert_not CommuteWatch.exists?(watch.id)
    end
  end
end
