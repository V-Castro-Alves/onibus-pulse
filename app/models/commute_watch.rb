# frozen_string_literal: true

class CommuteWatch < ApplicationRecord
  belongs_to :user

  DAY_NAMES = {
    1 => "Mon",
    2 => "Tue",
    3 => "Wed",
    4 => "Thu",
    5 => "Fri",
    6 => "Sat",
    7 => "Sun"
  }.freeze

  WEEKDAYS = [ 1, 2, 3, 4, 5 ].freeze
  WEEKENDS = [ 6, 7 ].freeze
  ALL_DAYS = [ 1, 2, 3, 4, 5, 6, 7 ].freeze

  scope :enabled, -> { where(active: true) }
  scope :ordered, -> { order(active: :desc, target_time: :asc, created_at: :desc) }

  validates :label, presence: true, length: { maximum: 80 }
  validates :route_id, :shape_id, :stop_id, presence: true
  validates :target_time, presence: true, format: { with: /\A([01]\d|2[0-3]):[0-5]\d\z/, message: "must be in HH:MM format" }
  validates :window_minutes, numericality: { only_integer: true, greater_than_or_equal_to: 5, less_than_or_equal_to: 120 }
  validates :notify_before_minutes, numericality: { only_integer: true, greater_than_or_equal_to: 1, less_than_or_equal_to: 60 }
  validate :validate_days_of_week

  def day_numbers
    days_of_week.to_s.split(",").map(&:strip).reject(&:blank?).map(&:to_i).uniq.sort
  end

  def day_numbers=(values)
    normalized = Array(values).map(&:to_i).select { |d| DAY_NAMES.key?(d) }.uniq.sort
    self.days_of_week = normalized.join(",")
  end

  def days_summary
    days = day_numbers
    return "Every day" if days == ALL_DAYS
    return "Weekdays" if days == WEEKDAYS
    return "Weekends" if days == WEEKENDS

    days.filter_map { |d| DAY_NAMES[d] }.join(", ")
  end

  def target_datetime_for(now, time_zone: Rails.configuration.x.transit_time_zone)
    zone = ActiveSupport::TimeZone[time_zone] || ActiveSupport::TimeZone["UTC"]
    local_now = now.in_time_zone(zone)
    nearest_target_datetime(local_now, zone)
  end

  def active_at?(now = Time.current, time_zone: Rails.configuration.x.transit_time_zone)
    return false unless active?

    zone = ActiveSupport::TimeZone[time_zone] || ActiveSupport::TimeZone["UTC"]
    local_now = now.in_time_zone(zone)

    candidate_target_datetimes(local_now, zone).any? do |target|
      day_numbers.include?(target.to_date.cwday) && (local_now - target).abs <= window_minutes.minutes
    end
  end

  # Selects the ETA pass whose arrival time is closest to target_time within the watch window.
  def matching_eta(etas, now: Time.current, time_zone: Rails.configuration.x.transit_time_zone)
    return nil if etas.blank?

    zone = ActiveSupport::TimeZone[time_zone] || ActiveSupport::TimeZone["UTC"]
    local_now = now.in_time_zone(zone)
    target = nearest_target_datetime(local_now, zone)

    candidates = etas.filter_map do |eta|
      eta_dt = parse_eta_time(eta.eta_time, local_now, zone)
      next unless eta_dt

      diff = (eta_dt - target).abs
      next if diff > window_minutes.minutes

      { eta: eta, diff: diff }
    end

    candidates.min_by { |c| c[:diff] }&.dig(:eta)
  end

  private

  def candidate_target_datetimes(local_now, zone)
    hour, minute = target_time.split(":").map(&:to_i)
    [ -1, 0, 1 ].map do |offset|
      date = local_now.to_date + offset.days
      zone.local(date.year, date.month, date.day, hour, minute, 0)
    end
  end

  def nearest_target_datetime(local_now, zone)
    candidate_target_datetimes(local_now, zone).min_by { |candidate| (local_now - candidate).abs }
  end

  def validate_days_of_week
    days = day_numbers
    if days.empty? || !days.all? { |d| DAY_NAMES.key?(d) }
      errors.add(:days_of_week, "must include at least one valid day of the week")
    end
  end

  def parse_eta_time(time_str, local_now, zone)
    match = /\A(\d{1,2}):(\d{2}):(\d{2})\z/.match(time_str.to_s.strip)
    return nil unless match

    candidate = zone.local(local_now.year, local_now.month, local_now.day, match[1].to_i, match[2].to_i, match[3].to_i)
    if candidate < local_now - 12.hours
      candidate += 1.day
    elsif candidate > local_now + 12.hours
      candidate -= 1.day
    end
    candidate
  end
end
