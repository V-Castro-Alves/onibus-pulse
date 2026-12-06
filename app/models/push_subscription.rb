# frozen_string_literal: true

class PushSubscription < ApplicationRecord
  validates :endpoint, presence: true, uniqueness: true, format: { with: /\Ahttps?:\/\/\S+\z/i }
  validates :p256dh_key, presence: true
  validates :auth_key, presence: true
end
