# frozen_string_literal: true

require "test_helper"

module OnibusPulse
  class EtaCalculatorTest < ActiveSupport::TestCase
    setup do
      @zone = ActiveSupport::TimeZone["America/Sao_Paulo"]
    end

    test "calculates exact ETA for delayed, on-time, and arrived live trips sorted by soonest" do
      now = @zone.local(2026, 6, 15, 12, 0, 0)
      calculator = EtaCalculator.new(time_zone: "America/Sao_Paulo", clock: -> { now })

      stop_times = [
        {
          "stop_id" => "ST1",
          "times" => [
            { "trip_id" => "TR_LATE", "arrival_time" => "12:10:00" },
            { "trip_id" => "TR_SOON", "arrival_time" => "12:04:00" },
            { "trip_id" => "TR_PAST", "arrival_time" => "11:58:00" }
          ]
        }
      ]
      realtime_trips = [
        { "shape_id" => "SH1", "trip_status" => "LIVE", "trip_id" => "TR_LATE", "trip_delay" => 120, "vehicle_prefix" => "BUS2" },
        { "shape_id" => "SH1", "trip_status" => "LIVE", "trip_id" => "TR_SOON", "trip_delay" => 0, "vehicle_prefix" => "BUS1" },
        { "shape_id" => "SH1", "trip_status" => "LIVE", "trip_id" => "TR_PAST", "trip_delay" => 0, "vehicle_prefix" => "BUS0" },
        { "shape_id" => "SH1", "trip_status" => "SCHEDULED", "trip_id" => "TR_SOON", "trip_delay" => 0, "vehicle_prefix" => "IGNORED" },
        { "shape_id" => "OTHER", "trip_status" => "LIVE", "trip_id" => "TR_SOON", "trip_delay" => 0, "vehicle_prefix" => "OTHER_BUS" }
      ]

      results = calculator.call(stop_times:, realtime_trips:, shape_id: "SH1", stop_id: "ST1")

      assert_equal %w[BUS0 BUS1 BUS2], results.map(&:vehicle_prefix)

      arrived = results[0]
      assert_equal "Arrived", arrived.status
      assert_equal 0, arrived.remaining_minutes
      assert_equal "11:58:00", arrived.eta_time

      soon = results[1]
      assert_equal "4m", soon.status
      assert_equal 4, soon.remaining_minutes
      assert_equal "12:04:00", soon.eta_time

      delayed = results[2]
      assert_equal "12m", delayed.status
      assert_equal 12, delayed.remaining_minutes
      assert_equal 120, delayed.delay_seconds
      assert_equal "12:12:00", delayed.eta_time
    end

    test "handles midnight rollover for standard and GTFS 24+ hour times" do
      now = @zone.local(2026, 6, 15, 23, 55, 0)
      calculator = EtaCalculator.new(time_zone: "America/Sao_Paulo", clock: -> { now })

      stop_times = [
        {
          "stop_id" => "ST1",
          "times" => [
            { "trip_id" => "TR_MIDNIGHT", "arrival_time" => "00:10:00" },
            { "trip_id" => "TR_GTFS24", "arrival_time" => "24:20:00" }
          ]
        }
      ]
      realtime_trips = [
        { "shape_id" => "SH1", "trip_status" => "LIVE", "trip_id" => "TR_MIDNIGHT", "trip_delay" => 60, "vehicle_prefix" => "BUS_A" },
        { "shape_id" => "SH1", "trip_status" => "LIVE", "trip_id" => "TR_GTFS24", "trip_delay" => 0, "vehicle_prefix" => "BUS_B" }
      ]

      results = calculator.call(stop_times:, realtime_trips:, shape_id: "SH1", stop_id: "ST1")

      assert_equal 2, results.length
      assert_equal "BUS_A", results[0].vehicle_prefix
      assert_equal 16, results[0].remaining_minutes
      assert_equal "00:11:00", results[0].eta_time

      assert_equal "BUS_B", results[1].vehicle_prefix
      assert_equal 25, results[1].remaining_minutes
      assert_equal "00:20:00", results[1].eta_time
    end

    test "raises StopNotFoundError when stop is not in shape" do
      calculator = EtaCalculator.new(time_zone: "America/Sao_Paulo", clock: -> { @zone.local(2026, 6, 15, 12, 0, 0) })

      assert_raises(EtaCalculator::StopNotFoundError) do
        calculator.call(stop_times: [ { "stop_id" => "OTHER", "times" => [] } ], realtime_trips: [], shape_id: "SH1", stop_id: "MISSING")
      end
    end
  end
end
