# frozen_string_literal: true

class CommuteWatch < ApplicationRecord
  belongs_to :user

  DAY_NAMES = {
    1 => "Seg",
    2 => "Ter",
    3 => "Qua",
    4 => "Qui",
    5 => "Sex",
    6 => "Sáb",
    7 => "Dom"
  }.freeze

  WEEKDAYS = [ 1, 2, 3, 4, 5 ].freeze
  WEEKENDS = [ 6, 7 ].freeze
  ALL_DAYS = [ 1, 2, 3, 4, 5, 6, 7 ].freeze

  scope :enabled, -> { where(active: true) }
  scope :ordered, -> { order(active: :desc, target_time: :asc, created_at: :desc) }

  validates :label, presence: true, length: { maximum: 80 }
  validates :route_id, :shape_id, :stop_id, presence: true
  validates :target_time, presence: true, format: { with: /\A([01]\d|2[0-3]):[0-5]\d\z/, message: "deve estar no formato HH:MM" }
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
    return "Todos os dias" if days == ALL_DAYS
    return "Dias úteis" if days == WEEKDAYS
    return "Fins de semana" if days == WEEKENDS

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

  # Computes an actionable departure cue & progress percentage from a live ETA
  # using notify_before_minutes as the user's walking/prep buffer.
  def departure_cue(eta)
    return nil unless eta

    buffer = notify_before_minutes.to_i
    remaining = eta.status == "Arrived" ? 0 : eta.remaining_minutes.to_i
    leave_in = remaining - buffer
    horizon = [ buffer * 2, 30 ].max.to_f
    progress_pct = (((horizon - [ remaining, 0 ].max) / horizon) * 100).round.clamp(8, 100)

    if remaining <= 0
      { level: :urgent, label: "Ônibus chegando agora", detail: "No ponto", progress_pct: 100 }
    elsif leave_in <= 0
      { level: :urgent, label: "Saia agora", detail: "Dentro da sua margem de #{buffer} min", progress_pct: [ progress_pct, 88 ].max }
    elsif leave_in <= 5
      { level: :soon, label: "Saia em #{leave_in} min", detail: "Margem de #{buffer} min antes do ônibus", progress_pct: progress_pct }
    else
      { level: :calm, label: "Saia em #{leave_in} min", detail: "Margem de #{buffer} min antes do ônibus", progress_pct: progress_pct }
    end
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
      errors.add(:days_of_week, "deve incluir pelo menos um dia da semana válido")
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
