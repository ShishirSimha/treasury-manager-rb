Rails.application.routes.draw do
  devise_for :users, skip: :registrations

  get "up" => "rails/health#show", as: :rails_health_check

  root "home#index"

  resource :cash_position, only: :show, controller: "cash_position"
  resources :audit_logs, only: :index
  resources :counterparties, except: [ :destroy ]
  resources :payments, except: [ :destroy ]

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
