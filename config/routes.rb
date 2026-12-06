Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  root "routes#index"

  get "routes", to: "routes#index", as: :routes
  get "routes/list", to: "routes#list", as: :routes_list
  get "routes/:route_id", to: "routes#show", as: :route
  get "routes/:route_id/shapes/:shape_id", to: "shapes#show", as: :route_shape
  get "stops/:shape_id", to: "shapes#stops", as: :shape_stops
  get "eta/:route_id/:shape_id/:stop_id", to: "etas#show", as: :eta

  resources :commute_watches, only: %i[index new create edit update destroy] do
    member do
      patch :toggle
    end
  end
end
