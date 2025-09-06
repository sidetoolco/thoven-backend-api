Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Authentication routes with custom controllers
  devise_for :users, controllers: {
    sessions: "api/v1/auth/sessions",
    registrations: "api/v1/auth/registrations"
  }, path: "api/v1/auth", path_names: {
    sign_in: "login",
    sign_out: "logout",
    sign_up: "signup"
  }

  # Student authentication routes with custom controllers
  devise_for :students, controllers: {
    sessions: "api/v1/auth/student_sessions",
    registrations: "api/v1/auth/student_registrations"
  }, path: "api/v1/auth/students", path_names: {
    sign_in: "login",
    sign_out: "logout",
    sign_up: "signup"
  }

  # API routes
  namespace :api do
    namespace :v1 do
      get "health_check", to: "health_check#index"

      # Google Calendar integration
      resources :google_calendar, only: [] do
        collection do
          post :connect
          get :status
          delete :disconnect
        end
      end

      # General teacher discovery
      resources :teacher_finder, only: [ :index, :show ]

      # Teacher-specific routes
      namespace :teachers do
        resources :teacher_availabilities do
          collection do
            get :available_slots
          end
        end
        get :dashboard, to: "dashboard#index"
        resources :bundles, only: [ :index, :show, :create, :update, :destroy ]
        resources :bookings, only: [ :index, :show, :destroy ] do
          member do
            patch :approve
            patch :decline
          end
        end
      end

      # Parent-specific routes
      namespace :parents do
        get :dashboard, to: "dashboard#index"
        resources :bundles, only: [ :index, :show ] do
          collection do
            get :purchased
          end
          member do
            post :purchase
          end
        end
        resources :students, only: [ :index ] do
          resources :bookings, only: [ :index, :show, :create, :update, :destroy ] do
            collection do
              get :available_bundles
              get :available_times
            end
          end
        end
      end

      # Student-specific routes
      namespace :students do
        resources :bookings, only: [ :index, :show ], path: "my_bookings"
      end

      # Google Calendar integration (for any authenticated user)
      resources :google_calendar_integrations, only: [ :show, :create, :destroy ] do
        collection do
          get :auth_url
          post :callback
        end
      end



      # Admin-only teacher creation endpoint
      namespace :auth do
        resources :teacher_registrations, only: [ :create ]
      end
    end
  end

  # Defines the root path route ("/")
  root "api/v1/health_check#index"
end
