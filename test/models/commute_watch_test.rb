# frozen_string_literal: true

require "test_helper"

class CommuteWatchTest < ActiveSupport::TestCase
  setup do
    @zone = ActiveSupport::TimeZone["America/Sao_Paulo"]
    @user = create_user
  end

  test "validates required fields and target_time format" do
    watch = @user.commute_watches.new(
      label: "Going to College",
      route_id: "0041",
      shape_id: "0041-0",
      stop_id: "2553",
      target_time: "07:30",
      days_of_week: "1,2,3,4,5"
    )
    assert watch.valid?

    watch.target_time = "7:30"
    assert_not watch.valid?

    watch.target_time = "07:30"
    watch.day_numbers = []
    assert_not watch.valid?
  end

  test "formats human-readable days_summary" do
    watch = CommuteWatch.new(days_of_week: "1,2,3,4,5")
    assert_equal "Dias úteis", watch.days_summary

    watch.day_numbers = [ 6, 7 ]
    assert_equal "Fins de semana", watch.days_summary

    watch.day_numbers = [ 1, 2, 3, 4, 5, 6, 7 ]
    assert_equal "Todos os dias", watch.days_summary

    watch.day_numbers = [ 1, 3, 5 ]
    assert_equal "Seg, Qua, Sex", watch.days_summary
  end

  test "active_at? respects active flag, weekday, and watch window in transit timezone" do
    watch = CommuteWatch.new(
      label: "To College",
      route_id: "0041",
      shape_id: "0041-0",
      stop_id: "2553",
      target_time: "07:30",
      days_of_week: "1,2,3,4,5",
      window_minutes: 30,
      active: true
    )

    # Monday 07:15 -> inside window (07:00..08:00)
    monday_in_window = @zone.local(2026, 6, 15, 7, 15, 0)
    assert watch.active_at?(monday_in_window)

    # Monday 08:15 -> outside window
    monday_outside = @zone.local(2026, 6, 15, 8, 15, 0)
    assert_not watch.active_at?(monday_outside)

    # Sunday 07:15 -> wrong day of week
    sunday = @zone.local(2026, 6, 14, 7, 15, 0)
    assert_not watch.active_at?(sunday)

    # Paused watch -> inactive even inside window
    watch.active = false
    assert_not watch.active_at?(monday_in_window)
  end

  test "matching_eta picks the pass closest to target_time within window_minutes" do
    watch = CommuteWatch.new(
      target_time: "07:30",
      window_minutes: 25
    )
    now = @zone.local(2026, 6, 15, 7, 10, 0)

    etas = [
      OnibusPulse::EtaCalculator::Eta.new("BUS1", "07:12:00", 0, "07:12:00", 2, "2m"),
      OnibusPulse::EtaCalculator::Eta.new("BUS2", "07:30:00", 120, "07:32:00", 22, "22m"),
      OnibusPulse::EtaCalculator::Eta.new("BUS3", "08:10:00", 0, "08:10:00", 60, "60m")
    ]

    matched = watch.matching_eta(etas, now:)
    assert_equal "BUS2", matched.vehicle_prefix

    far_only = [ etas.last ]
    assert_nil watch.matching_eta(far_only, now:)
  end

  test "active_at? and matching_eta handle midnight-crossing night bus windows" do
    watch = @user.commute_watches.new(
      label: "Night Bus",
      route_id: "0044",
      shape_id: "0044-0",
      stop_id: "2553",
      target_time: "00:10",
      days_of_week: "2", # Tuesday 00:10
      window_minutes: 30,
      active: true
    )

    # Monday 23:50 is 20 minutes before Tuesday 00:10 -> active!
    monday_night = @zone.local(2026, 6, 15, 23, 50, 0)
    assert watch.active_at?(monday_night)

    # Sunday 23:50 is before Monday 00:10 (not Tuesday) -> inactive!
    sunday_night = @zone.local(2026, 6, 14, 23, 50, 0)
    assert_not watch.active_at?(sunday_night)

    eta = OnibusPulse::EtaCalculator::Eta.new("NIGHT1", "00:10:00", 0, "00:10:00", 20, "20m")
    assert_equal "NIGHT1", watch.matching_eta([ eta ], now: monday_night)&.vehicle_prefix
  end

  test "departure_cue computes calm, soon, urgent, and arrived cues from notify_before_minutes" do
    watch = CommuteWatch.new(notify_before_minutes: 10)

    calm_eta = OnibusPulse::EtaCalculator::Eta.new("B1", "07:30:00", 0, "07:30:00", 22, "22m")
    calm = watch.departure_cue(calm_eta)
    assert_equal :calm, calm[:level]
    assert_equal "Saia em 12 min", calm[:label]

    soon_eta = OnibusPulse::EtaCalculator::Eta.new("B2", "07:30:00", 0, "07:30:00", 14, "14m")
    soon = watch.departure_cue(soon_eta)
    assert_equal :soon, soon[:level]
    assert_equal "Saia em 4 min", soon[:label]

    urgent_eta = OnibusPulse::EtaCalculator::Eta.new("B3", "07:30:00", 0, "07:30:00", 8, "8m")
    urgent = watch.departure_cue(urgent_eta)
    assert_equal :urgent, urgent[:level]
    assert_equal "Saia agora", urgent[:label]

    arrived_eta = OnibusPulse::EtaCalculator::Eta.new("B4", "07:30:00", 0, "07:30:00", 0, "Arrived")
    arrived = watch.departure_cue(arrived_eta)
    assert_equal :urgent, arrived[:level]
    assert_equal "Ônibus chegando agora", arrived[:label]
    assert_equal 100, arrived[:progress_pct]

    assert_nil watch.departure_cue(nil)
  end
end
