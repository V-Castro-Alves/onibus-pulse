# frozen_string_literal: true

require "test_helper"

class CommuteWatchesControllerTest < ActionDispatch::IntegrationTest
  setup do
    stub_request(:get, "https://onibus.info/api/routes/group")
      .to_return(status: 200, body: [].to_json)
  end

  test "GET /commute_watches/new pre-fills route and stop details" do
    get new_commute_watch_path(
      route_id: "0041",
      shape_id: "0041-0",
      stop_id: "2553",
      stop_name: "Terminal Norte",
      direction_headsign: "Norte / Centro - Ida"
    )

    assert_response :success
    assert_select "input[name='commute_watch[route_id]'][value='0041']"
    assert_select "input[name='commute_watch[stop_id]'][value='2553']"
    assert_select ".watch-summary-card", /Terminal Norte/
  end

  test "full CRUD and toggle flow for pinned commutes" do
    assert_difference("CommuteWatch.count", 1) do
      post commute_watches_path, params: {
        commute_watch: {
          label: "Going to College",
          route_id: "0041",
          shape_id: "0041-0",
          stop_id: "2553",
          stop_name: "Terminal Norte",
          target_time: "07:30",
          window_minutes: 30,
          notify_before_minutes: 15,
          active: true,
          day_numbers: %w[1 2 3 4 5]
        }
      }
    end

    assert_redirected_to root_path
    follow_redirect!
    assert_select ".pinned-card .pinned-label", "Going to College"
    assert_select ".pinned-card .pinned-time", "07:30"

    watch = CommuteWatch.last
    assert_equal "Weekdays", watch.days_summary

    # Toggle pause
    patch toggle_commute_watch_path(watch)
    assert_redirected_to root_path
    assert_not watch.reload.active?

    # Edit & update
    get edit_commute_watch_path(watch)
    assert_response :success

    patch commute_watch_path(watch), params: {
      commute_watch: {
        label: "College Morning Bus",
        target_time: "07:45",
        day_numbers: %w[1 3 5]
      }
    }
    assert_redirected_to root_path
    watch.reload
    assert_equal "College Morning Bus", watch.label
    assert_equal "07:45", watch.target_time
    assert_equal "Mon, Wed, Fri", watch.days_summary

    # JSON index
    get commute_watches_path(format: :json)
    assert_response :success
    body = JSON.parse(response.body)
    assert_equal 1, body.length
    assert_equal "College Morning Bus", body.first["label"]

    # Destroy
    assert_difference("CommuteWatch.count", -1) do
      delete commute_watch_path(watch)
    end
    assert_redirected_to root_path
  end

  test "POST /commute_watches rejects invalid payload with 422" do
    assert_no_difference("CommuteWatch.count") do
      post commute_watches_path, params: {
        commute_watch: {
          label: "",
          route_id: "0041",
          shape_id: "0041-0",
          stop_id: "2553",
          target_time: "invalid",
          day_numbers: []
        }
      }
    end

    assert_response :unprocessable_entity
    assert_select ".form-errors"
  end
end
