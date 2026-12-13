# frozen_string_literal: true

class CommuteWatchesController < ApplicationController
  before_action :require_authentication
  before_action :set_commute_watch, only: %i[edit update destroy toggle live_card]

  def index
    @commute_watches = current_user.commute_watches.ordered

    respond_to do |format|
      format.html { redirect_to root_path }
      format.json { render json: @commute_watches }
    end
  end

  def new
    @commute_watch = current_user.commute_watches.new(
      route_id: params[:route_id],
      route_name: params[:route_name],
      shape_id: params[:shape_id],
      direction_headsign: params[:direction_headsign],
      stop_id: params[:stop_id],
      stop_name: params[:stop_name],
      target_time: params[:target_time].presence || default_target_time,
      label: default_label(params[:route_id], params[:stop_name])
    )
  end

  def create
    @commute_watch = current_user.commute_watches.new(commute_watch_params)

    if @commute_watch.save
      redirect_to root_path, notice: "Trajeto \"#{@commute_watch.label}\" fixado para #{@commute_watch.target_time}."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @commute_watch.update(commute_watch_params)
      redirect_to root_path, notice: "Trajeto \"#{@commute_watch.label}\" atualizado."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    label = @commute_watch.label
    @commute_watch.destroy
    redirect_to root_path, notice: "Trajeto \"#{label}\" removido."
  end

  def toggle
    @commute_watch.update!(active: !@commute_watch.active?)
    redirect_to root_path
  end

  def live_card
    @result = transit_service.stop_etas(
      route_id: @commute_watch.route_id,
      shape_id: @commute_watch.shape_id,
      stop_id: @commute_watch.stop_id
    )
    @matched_eta = @commute_watch.matching_eta(@result.etas) || @result.etas.first
    @time_zone = ActiveSupport::TimeZone[Rails.configuration.x.transit_time_zone] || ActiveSupport::TimeZone["UTC"]
    @live_tracking_payload = build_live_tracking_payload
  end

  private

  def set_commute_watch
    @commute_watch = current_user.commute_watches.find(params[:id])
  end

  def commute_watch_params
    params.require(:commute_watch).permit(
      :label,
      :route_id,
      :route_name,
      :shape_id,
      :direction_headsign,
      :stop_id,
      :stop_name,
      :target_time,
      :window_minutes,
      :notify_before_minutes,
      :active,
      day_numbers: []
    )
  end

  def default_target_time
    zone = ActiveSupport::TimeZone[Rails.configuration.x.transit_time_zone] || ActiveSupport::TimeZone["UTC"]
    Time.current.in_time_zone(zone).strftime("%H:%M")
  end

  def default_label(route_id, stop_name)
    return "" if route_id.blank?
    return "Linha #{route_id} — #{stop_name}".truncate(80) if stop_name.present?

    "Linha #{route_id}"
  end

  def build_live_tracking_payload
    stops = transit_service.shape_stops(@commute_watch.shape_id).select do |stop|
      stop[:lat].is_a?(Numeric) && stop[:lon].is_a?(Numeric) && (stop[:lat] != 0 || stop[:lon] != 0)
    end
    return nil if stops.empty?

    bus = if @result.status == :ok && @matched_eta
      severity = @matched_eta.delay_seconds >= 300 ? "severe" : (@matched_eta.delay_seconds > 60 ? "delayed" : "on-time")
      {
        vehicle_prefix: @matched_eta.vehicle_prefix,
        remaining_minutes: @matched_eta.remaining_minutes,
        eta_time: @matched_eta.eta_time.to_s.first(5),
        status: @matched_eta.status,
        severity: severity
      }
    end

    {
      route_id: @commute_watch.route_id,
      target_stop_id: @commute_watch.stop_id.to_s,
      stops: stops,
      bus: bus
    }
  rescue OnibusPulse::UpstreamError
    nil
  end
end
