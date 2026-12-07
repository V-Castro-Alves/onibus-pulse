class ShapesController < ApplicationController
  def show
    @route_id = params[:route_id]
    @shape_id = params[:shape_id]
    @stops = transit_service.shape_stops(@shape_id)
    @error = nil
  rescue OnibusPulse::UpstreamError
    @stops = []
    @error = "Não foi possível carregar os pontos deste sentido."
  end

  def stops
    stops = transit_service.shape_stops(params[:shape_id])

    if stops.empty?
      render json: { error: "Shape not found" }, status: :not_found
    else
      render json: stops
    end
  rescue OnibusPulse::UpstreamError
    render json: { error: "Failed to fetch stops" }, status: :bad_gateway
  end
end
