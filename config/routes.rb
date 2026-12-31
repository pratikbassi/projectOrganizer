Rails.application.routes.draw do
  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Shows the emails sent in development.
  mount LetterOpenerWeb::Engine, at: "/letter_opener" if Rails.env.development?

  namespace :api, defaults: { format: :json } do
    resource :session, only: %i[ show create destroy ]
    resource :sign_up_request, only: :create
    resource :sign_up, only: %i[ show create ]
    resource :password_reset, only: %i[ create update ]
    resource :invitation_acceptance, only: %i[ show create ]
    resource :progress, only: :show, controller: "progress"
    resources :ticket_searches, only: :index
    resources :overlaps, only: :index do
      get :count, on: :collection
      member do
        post :dismiss
        post :link
        post :merge
      end
    end

    resources :teams, only: :create do
      scope module: :teams do
        resources :memberships, only: %i[ index update destroy ]
        resources :invitations, only: %i[ index create destroy ] do
          post :resend, on: :member
        end
        resources :projects, only: %i[ index create ]
      end
    end

    resources :projects, only: %i[ show update ] do
      member do
        post :archive
        post :restore
      end
      scope module: :projects do
        resources :participants, only: :index
        resources :shares, only: %i[ index create update destroy ]
        resources :tickets, only: %i[ index show create update destroy ] do
          resources :comments, only: %i[ index create update destroy ]
          resources :links, only: %i[ index create destroy ]
        end
        resources :columns, only: %i[ create update destroy ]
      end
    end
  end

  # React renders every page. The named ones are linked from emails.
  root "home#index"
  get "sign-in", to: "home#index", as: :sign_in
  get "sign-up/complete", to: "home#index", as: :complete_sign_up
  get "reset-password", to: "home#index", as: :reset_password
  get "invitations/accept", to: "home#index", as: :accept_invitation
  get "*path", to: "home#index", format: false, constraints: ->(request) {
    !request.path.start_with?("/api/", "/rails/") && File.extname(request.path).empty?
  }
end
