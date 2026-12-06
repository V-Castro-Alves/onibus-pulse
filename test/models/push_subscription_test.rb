# frozen_string_literal: true

require "test_helper"

class PushSubscriptionTest < ActiveSupport::TestCase
  test "validates endpoint format, uniqueness, and keys" do
    user = create_user
    sub = user.push_subscriptions.new(
      endpoint: "https://fcm.googleapis.com/fcm/send/abc123",
      p256dh_key: "p256dh-sample-key",
      auth_key: "auth-sample-key"
    )
    assert sub.valid?
    sub.save!

    duplicate = user.push_subscriptions.new(
      endpoint: sub.endpoint,
      p256dh_key: "other",
      auth_key: "other"
    )
    assert_not duplicate.valid?

    invalid_url = user.push_subscriptions.new(
      endpoint: "not-a-url",
      p256dh_key: "k",
      auth_key: "a"
    )
    assert_not invalid_url.valid?
  end
end
