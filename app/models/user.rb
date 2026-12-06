# frozen_string_literal: true

class User < ApplicationRecord
  has_secure_password

  has_many :sessions, dependent: :destroy
  has_many :commute_watches, dependent: :destroy
  has_many :push_subscriptions, dependent: :destroy
  has_many :assistant_messages, dependent: :destroy

  normalizes :email_address, with: ->(email) { email.strip.downcase }

  validates :email_address,
            presence: true,
            uniqueness: true,
            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :name, length: { maximum: 80 }
  validates :password, length: { minimum: 8 }, allow_nil: true

  def display_name
    name.presence || email_address.split("@").first
  end
end
