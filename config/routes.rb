Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  root "signals#index"
  resources :signals, only: %i[create]
  resources :investigations, only: %i[show] do
    member do
      patch :resolve
      patch :reopen
    end
  end
  resources :response_actions, only: %i[update]
  resources :telemetry_events, only: %i[show]
  resource :quality, only: %i[show], controller: "quality"
  resources :audit_logs, only: %i[index], path: "audit"
  resource :role, only: %i[update]
  resource :demo_reset, only: %i[create]
end
