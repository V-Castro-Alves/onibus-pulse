class EtasController < ApplicationController
  def show
    @route_id = params[:route_id]
    @shape_id = params[:shape_id]
    @stop_id = params[:stop_id]
    @stop_name = params[:stop_name].presence
    @direction_headsign = params[:direction_headsign].presence
    @back_path = safe_return_path(params[:return_to]) ||
      route_shape_path(@route_id, @shape_id, direction_headsign: @direction_headsign)
    @pinned_watches = if authenticated?
      current_user.commute_watches.where(route_id: @route_id, shape_id: @shape_id, stop_id: @stop_id).ordered
    else
      []
    end
    @result = transit_service.stop_etas(
      route_id: @route_id,
      shape_id: @shape_id,
      stop_id: @stop_id
    )
    @time_zone = ActiveSupport::TimeZone[Rails.configuration.x.transit_time_zone] || ActiveSupport::TimeZone["UTC"]

    respond_to do |format|
      format.html
      format.json { render_json_result }
    end
  end

  private

  def safe_return_path(raw_path)
    path = raw_path.to_s
    return nil if path.blank?
    return nil unless path.start_with?("/") && !path.start_with?("//")

    path
  end

  def render_json_result
    case @result.status
    when :ok, :empty
      render json: @result.etas.map(&:to_h)
    when :not_found
      render json: { error: @result.error }, status: :not_found
    when :unavailable
      render json: { error: @result.error }, status: :bad_gateway
    end
  end
end
