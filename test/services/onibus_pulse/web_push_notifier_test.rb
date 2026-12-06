# frozen_string_literal: true

require "test_helper"

module OnibusPulse
  class WebPushNotifierTest < ActiveSupport::TestCase
    test "broadcasts JSON payload to all subscriptions when configured" do
      user = create_user
      user.push_subscriptions.create!(
        endpoint: "https://push.example.com/device-1",
        p256dh_key: "p256-1",
        auth_key: "auth-1"
      )

      sent = []
      notifier = WebPushNotifier.new(
        public_key: "pub-key",
        private_key: "priv-key",
        subject: "mailto:test@example.com",
        sender: ->(**args) { sent << args }
      )

      count = notifier.broadcast(
        title: "Going to College — Line 0041",
        body: "Bus #2601 is 10 min away.",
        path: "/eta/0041/0041-0/2553"
      )

      assert_equal 1, count
      assert_equal 1, sent.size
      assert_equal "https://push.example.com/device-1", sent.first[:endpoint]
      payload = JSON.parse(sent.first[:message])
      assert_equal "Going to College — Line 0041", payload["title"]
      assert_equal "/eta/0041/0041-0/2553", payload["path"]
    end

    test "returns 0 without sending when VAPID keys are not configured" do
      user = create_user(email: "unconfigured@example.com")
      user.push_subscriptions.create!(
        endpoint: "https://push.example.com/device-2",
        p256dh_key: "p256-2",
        auth_key: "auth-2"
      )

      called = false
      notifier = WebPushNotifier.new(public_key: nil, private_key: nil, sender: ->(**) { called = true })

      assert_not notifier.configured?
      assert_equal 0, notifier.broadcast(title: "Test", body: "Body")
      assert_not called
    end
  end
end
