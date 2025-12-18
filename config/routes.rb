Rails.application.routes.draw do
  namespace :api do
    namespace :v1 do
      resources :businesses, only: [:index, :show] do
        collection do
          get '/:id/summary', to: 'businesses#summary'
          get '/:id/eligibility', to: 'businesses#eligibility'
          get '/:id/payment_dashboard', to: 'businesses#payment_dashboard'
          get '/:id/risk_profile', to: 'businesses#risk_profile'
        end
      end

      resources :funding_applications, only: [:index, :show] do
        collection do
          get '/:id/payment_status', to: 'funding_applications#payment_status'
          post '/:id/payments', to: 'funding_applications#payments'
          post '/:id/offers', to: 'funding_applications#offers'
        end
      end

      resources :reports, only: [] do
        collection do
          get '/overdue', to: 'reports#overdue'
        end
      end

      resources :funding_offers, only: [:show] do
        collection do
          put '/:id/accept', to: 'funding_offers#accept'
          put '/:id/decline', to: 'funding_offers#decline'
          get '/:id/payment_schedule', to: 'funding_offers#payment_schedule'
        end
      end
    end
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
