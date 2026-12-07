# frozen_string_literal: true

require "test_helper"

class CheckCommuteWatchesJobTest < ActiveSupport::TestCase
  setup do
    @zone = ActiveSupport::TimeZone["America/Sao_Paulo"]
    @user = create_user(email: "alice@example.com")
    @other_user = create_user(email: "bob@example.com")
    @subscription = @user.push_subscriptions.create!(
      endpoint: "https://push.example.com/commuter",
      p256dh_key: "p256-key",
      auth_key: "auth-key"
    )
    @other_subscription = @other_user.push_subscriptions.create!(
      endpoint: "https://push.example.com/bob",
      p256dh_key: "bob-p256",
      auth_key: "bob-auth"
    )
    @watch = @user.commute_watches.create!(
      label: "Going to College",
      route_id: "0041",
      shape_id: "0041-0",
      stop_id: "2553",
      stop_name: "Terminal Norte",
      target_time: "07:30",
      days_of_week: "1,2,3,4,5",
      window_minutes: 30,
      notify_before_minutes: 15,
      active: true
    )
  end

  test "sends notification once when bus enters threshold, deduplicates, and re-alerts on significant delay change" do
    now = @zone.local(2026, 6, 15, 7, 20, 0) # Monday
    sent = []
    notifier = OnibusPulse::WebPushNotifier.new(
      public_key: "pub",
      private_key: "priv",
      sender: ->(**args) { sent << args }
    )

    # First check: bus is 12m away (+120s delay) -> should notify
    stub_eta_service = build_stub_service([
      OnibusPulse::EtaCalculator::Eta.new("2601", "07:30:00", 120, "07:32:00", 12, "12m")
    ], now)

    count = CheckCommuteWatchesJob.new.perform(now:, transit_service: stub_eta_service, notifier:)
    assert_equal 1, count
    assert_equal 1, sent.size
    assert_equal "https://push.example.com/commuter", sent.last[:endpoint]
    payload = JSON.parse(sent.last[:message])
    assert_equal "Going to College — Linha 0041", payload["title"]
    assert_includes payload["body"], "Ônibus #2601 a 12 min de Terminal Norte"
    assert_includes payload["body"], "+2 min de atraso"

    # Second check 1 minute later with similar delay (+140s) -> deduplicated, no notification
    later = @zone.local(2026, 6, 15, 7, 21, 0)
    stub_same = build_stub_service([
      OnibusPulse::EtaCalculator::Eta.new("2601", "07:30:00", 140, "07:32:20", 11, "11m")
    ], later)
    assert_equal 0, CheckCommuteWatchesJob.new.perform(now: later, transit_service: stub_same, notifier:)
    assert_equal 1, sent.size

    # Third check: delay jumps to +360s (+6m, delta 240s >= 180s) -> sends updated alert!
    stub_delayed = build_stub_service([
      OnibusPulse::EtaCalculator::Eta.new("2601", "07:30:00", 360, "07:36:00", 15, "15m")
    ], later)
    assert_equal 1, CheckCommuteWatchesJob.new.perform(now: later, transit_service: stub_delayed, notifier:)
    assert_equal 2, sent.size
    assert_includes JSON.parse(sent.last[:message])["body"], "+6 min de atraso"
  end

  test "does not notify when bus is still outside notify_before_minutes" do
    now = @zone.local(2026, 6, 15, 7, 5, 0) # Monday, inside 30m window, bus is 25m away (> 15m threshold)
    sent = []
    notifier = OnibusPulse::WebPushNotifier.new(
      public_key: "pub",
      private_key: "priv",
      sender: ->(**args) { sent << args }
    )
    stub_far = build_stub_service([
      OnibusPulse::EtaCalculator::Eta.new("2601", "07:30:00", 0, "07:30:00", 25, "25m")
    ], now)

    assert_equal 0, CheckCommuteWatchesJob.new.perform(now:, transit_service: stub_far, notifier:)
    assert_empty sent
  end

  private

  def build_stub_service(etas, now)
    result = OnibusPulse::TransitService::EtaResult.new(status: :ok, etas:, fetched_at: now, error: nil)
    stub = Object.new
    stub.define_singleton_method(:stop_etas) { |**| result }
    stub
  end
end
