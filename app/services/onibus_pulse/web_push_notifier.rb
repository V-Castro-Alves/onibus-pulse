# frozen_string_literal: true

require "json"

module OnibusPulse
  class WebPushNotifier
    def initialize(
      public_key: ENV["VAPID_PUBLIC_KEY"],
      private_key: ENV["VAPID_PRIVATE_KEY"],
      subject: ENV.fetch("VAPID_SUBJECT", "mailto:admin@onibus-pulse.local"),
      sender: nil
    )
      @public_key = public_key
      @private_key = private_key
      @subject = subject
      @sender = sender || method(:deliver_with_web_push)
    end

    def configured?
      @public_key.present? && @private_key.present?
    end

    def broadcast(title:, body:, path: "/", tag: "onibus-pulse", subscriptions: PushSubscription.all)
      return 0 unless configured?

      payload = JSON.generate({ title:, body:, path:, tag: })
      delivered = 0

      subscriptions.each do |subscription|
        deliver_one(subscription, payload)
        delivered += 1
      rescue StandardError => e
        handle_delivery_error(subscription, e)
      end

      delivered
    end

    private

    def deliver_one(subscription, payload)
      @sender.call(
        message: payload,
        endpoint: subscription.endpoint,
        p256dh: subscription.p256dh_key,
        auth: subscription.auth_key,
        vapid: {
          subject: @subject,
          public_key: @public_key,
          private_key: @private_key
        }
      )
    end

    def deliver_with_web_push(**args)
      require "web_push"
      WebPush.payload_send(**args)
    end

    def handle_delivery_error(subscription, error)
      expired_classes = %w[WebPush::ExpiredSubscription WebPush::InvalidSubscription]
      if expired_classes.include?(error.class.name)
        Rails.logger.info("Removing expired PushSubscription ##{subscription.id}: #{error.class}")
        subscription.destroy
      else
        Rails.logger.error("WebPush delivery failed for ##{subscription.id}: #{error.class}: #{error.message}")
      end
    end
  end
end
