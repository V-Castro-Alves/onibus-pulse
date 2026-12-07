class RoutesController < ApplicationController
  def index
    @query = params[:q].to_s

    respond_to do |format|
      format.html do
        @commute_watches = authenticated? ? current_user.commute_watches.ordered : []
        @hero_watch = select_hero_watch(@commute_watches, selected_id: params[:watch_id])
        @other_watches = @commute_watches.reject { |watch| watch == @hero_watch }
        @routes = transit_service.flat_routes(query: @query)
        @error = nil
      rescue OnibusPulse::UpstreamError
        @commute_watches ||= authenticated? ? current_user.commute_watches.ordered : []
        @hero_watch ||= select_hero_watch(@commute_watches, selected_id: params[:watch_id])
        @other_watches ||= @commute_watches.reject { |watch| watch == @hero_watch }
        @routes = []
        @error = "Não foi possível carregar as linhas de ônibus agora. Tente novamente."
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
        @error = "Não foi possível carregar os sentidos desta linha."
      end
      format.json { render json: { error: "Failed to fetch route directions" }, status: :bad_gateway }
    end
  end

  private

  def select_hero_watch(watches, selected_id: nil)
    if selected_id.present?
      selected = watches.find { |w| w.id.to_s == selected_id.to_s }
      return selected if selected
    end

    enabled = watches.select(&:active?)
    return nil if enabled.empty?

    enabled.find { |w| w.active_at? } || enabled.first
  end
end
