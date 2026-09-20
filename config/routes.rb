Rails.application.routes.draw do
  devise_for :users, skip: :registrations
  devise_scope :user do
    get "users/sign_up", to: "devise/registrations#new", as: :new_user_registration
    post "users/sign_up", to: "devise/registrations#create", as: :user_registration
    get "users/edit", to: "devise/registrations#edit", as: :edit_user_registration
    match "users/sign_up", to: "devise/registrations#update", via: [ :put, :patch ]
    delete "users/sign_up", to: "devise/registrations#destroy"
  end

  get "up" => "rails/health#show", as: :rails_health_check

  root "home#index"

  resources :users

  resources :tasks, only: %i[index show] do
    member do
      patch :approve
      patch :reject
    end
  end

  resources :accounts do
    member do
      patch :deactivate
      patch :adjust_balance
    end
    resources :transactions, except: [ :destroy ]
  end

  resources :transactions, only: [] do
    member { patch :void }
  end
end
