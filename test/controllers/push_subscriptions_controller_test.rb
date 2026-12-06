# frozen_string_literal: true

require "test_helper"

class PushSubscriptionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user
    sign_in_as(@user)
  end

  test "POST /push_subscriptions creates or updates a subscription and DELETE removes it" do
    assert_difference("PushSubscription.count", 1) do
      post push_subscriptions_path, params: {
        push_subscription: {
          endpoint: "https://push.example.com/sub/1",
          p256dh_key: "key-1",
          auth_key: "auth-1"
        }
      }, as: :json
    end
    assert_response :created

    # Upsert same endpoint
    assert_no_difference("PushSubscription.count") do
      post push_subscriptions_path, params: {
        push_subscription: {
          endpoint: "https://push.example.com/sub/1",
          p256dh_key: "key-2",
          auth_key: "auth-2"
        }
      }, as: :json
    end
    assert_response :created
    assert_equal "key-2", PushSubscription.last.p256dh_key

    assert_difference("PushSubscription.count", -1) do
      delete push_subscriptions_path(endpoint: "https://push.example.com/sub/1"), as: :json
    end
    assert_response :no_content
  end

  test "POST /push_subscriptions returns 422 on invalid subscription" do
    post push_subscriptions_path, params: {
      push_subscription: {
        endpoint: "",
        p256dh_key: "",
        auth_key: ""
      }
    }, as: :json

    assert_response :unprocessable_entity
  end

  test "GET /manifest.json and /service-worker serve PWA assets" do
    get pwa_manifest_path(format: :json)
    assert_response :success
    manifest = JSON.parse(response.body)
    assert_equal "Onibus Pulse", manifest["name"]

    get pwa_service_worker_path
    assert_response :success
    assert_includes response.body, 'addEventListener("push"'
  end

  test "POST /push_subscriptions/test returns 503 when VAPID keys are missing and 200 when configured" do
    original = { "VAPID_PUBLIC_KEY" => ENV["VAPID_PUBLIC_KEY"], "VAPID_PRIVATE_KEY" => ENV["VAPID_PRIVATE_KEY"] }
    ENV.delete("VAPID_PUBLIC_KEY")
    ENV.delete("VAPID_PRIVATE_KEY")

    post test_push_subscription_path, as: :json
    assert_response :service_unavailable

    ENV["VAPID_PUBLIC_KEY"] = "test-pub"
    ENV["VAPID_PRIVATE_KEY"] = "test-priv"

    post test_push_subscription_path, as: :json
    assert_response :ok
    assert_equal 0, JSON.parse(response.body)["delivered"]
  ensure
    original.each { |k, v| v.nil? ? ENV.delete(k) : ENV[k] = v }
  end
end
