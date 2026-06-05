Rails.application.routes.draw do
  root "incidents#index"

  resources :incidents, only: %i[index new create show] do
    collection do
      get :alphabetical
    end
  end

  post "api/slack/command" => "slack#command"
  post "api/slack/action" => "slack#action"

  get "up" => "rails/health#show", as: :rails_health_check
end
