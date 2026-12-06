class RoutesController < ApplicationController
  def index
    @query = params[:q].to_s

    respond_to do |format|
      format.html do
        @commute_watches = CommuteWatch.ordered
        @routes = transit_service.flat_routes(query: @query)
        @error = nil
      rescue OnibusPulse::UpstreamError
        @commute_watches ||= CommuteWatch.ordered
        @routes = []
        @error = "Could not load bus routes right now. Please try again."
      end

      format.json do
        render json: transit_service.grouped_routes
      rescue OnibusPulse::UpstreamError
        render json: { error: "Failed to fetch routes" }, status: :bad_gateway
      end
    end
  end

  def list
    render json: transit_service.flat_routes(query: params[:q])
  rescue OnibusPulse::UpstreamError
    render json: { error: "Failed to fetch routes" }, status: :bad_gateway
  end

  def show
    @route_id = params[:route_id]
    @trips = transit_service.route_directions(@route_id)

    respond_to do |format|
      format.html do
        @error = nil
      end

      format.json do
        if @trips.empty?
          render json: { error: "Route not found" }, status: :not_found
        else
          render json: @trips
        end
      end
    end
  rescue OnibusPulse::UpstreamError
    respond_to do |format|
      format.html do
        @trips = []
        @error = "Could not load directions for this route."
      end
      format.json { render json: { error: "Failed to fetch route directions" }, status: :bad_gateway }
    end
  end
end
