# frozen_string_literal: true

require "test_helper"
require "rake"

class WebPushRakeTest < ActiveSupport::TestCase
  setup do
    Rails.application.load_tasks if Rake::Task.tasks.empty?
    Rake::Task["web_push:status"].reenable
    Rake::Task["web_push:check_watches"].reenable
  end

  test "web_push:status prints VAPID, subscription, and watch summary" do
    output = capture_io { Rake::Task["web_push:status"].invoke }.first

    assert_includes output, "VAPID configured:"
    assert_includes output, "Transit timezone:"
    assert_includes output, "Push subscriptions:"
    assert_includes output, "Commute watches:"
  end

  test "web_push:check_watches warns when VAPID keys are missing" do
    with_env("VAPID_PUBLIC_KEY" => nil, "VAPID_PRIVATE_KEY" => nil) do
      output = capture_io { Rake::Task["web_push:check_watches"].invoke }.first
      assert_includes output, "VAPID keys are not configured"
    end
  end

  test "web_push:check_watches runs CheckCommuteWatchesJob when VAPID keys are present" do
    with_env("VAPID_PUBLIC_KEY" => "pub-key", "VAPID_PRIVATE_KEY" => "priv-key") do
      output = capture_io { Rake::Task["web_push:check_watches"].invoke }.first
      assert_includes output, "CheckCommuteWatchesJob finished: 0 commute watch(es) notified."
    end
  end

  private

  def with_env(overrides)
    previous = overrides.transform_values { nil }
    overrides.each_key { |key| previous[key] = ENV[key] }
    overrides.each { |key, value| value.nil? ? ENV.delete(key) : ENV[key] = value }
    yield
  ensure
    previous.each { |key, value| value.nil? ? ENV.delete(key) : ENV[key] = value }
  end
end
