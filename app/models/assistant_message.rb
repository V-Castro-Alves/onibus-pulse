# frozen_string_literal: true

class AssistantMessage < ApplicationRecord
  belongs_to :user

  ROLES = %w[user assistant].freeze

  scope :chronological, -> { order(created_at: :asc, id: :asc) }

  validates :role, inclusion: { in: ROLES }
  validates :content, presence: true
end
