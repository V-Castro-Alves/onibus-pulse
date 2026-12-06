# frozen_string_literal: true

namespace :web_push do
  desc "Generate a new VAPID keypair for PWA Web Push notifications"
  task generate_keys: :environment do
    require "web_push"

    vapid_key = WebPush.generate_key
    puts "Add these to your .env or environment:"
    puts "VAPID_PUBLIC_KEY=#{vapid_key.public_key}"
    puts "VAPID_PRIVATE_KEY=#{vapid_key.private_key}"
    puts "VAPID_SUBJECT=mailto:admin@onibus-pulse.local"
  end
end
