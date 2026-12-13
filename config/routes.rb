Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest, defaults: { format: :json }
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker, defaults: { format: :js }

  root "routes#index"

  get "routes", to: "routes#explore", as: :routes
  get "routes/list", to: "routes#list", as: :routes_list
  get "routes/:route_id", to: "routes#show", as: :route
  get "routes/:route_id/shapes/:shape_id", to: "shapes#show", as: :route_shape
  get "stops/:shape_id", to: "shapes#stops", as: :shape_stops
  get "eta/:route_id/:shape_id/:stop_id", to: "etas#show", as: :eta

  resource :session, only: %i[new create destroy]
  resource :registration, only: %i[new create]

  resources :commute_watches, only: %i[index new create edit update destroy] do
    member do
      patch :toggle
      get :live_card
    end
  end

  post "push_subscriptions", to: "push_subscriptions#create"
  delete "push_subscriptions", to: "push_subscriptions#destroy"
  post "push_subscriptions/test", to: "push_subscriptions#test_notification", as: :test_push_subscription

  resource :assistant, only: %i[show create destroy], controller: "assistant"
end
