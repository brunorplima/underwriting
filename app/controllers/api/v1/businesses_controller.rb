module Api
  module V1
    class BusinessesController < ApplicationController
      before_action :set_business, only: [:show, :summary, :eligibility, :payment_dashboard, :risk_profile]

      def index
        @businesses = Business.all
        render json: @businesses
      end

      def show
        render json: @business
      end

      def summary
        applications = @business.funding_applications

        render json: {
          funding_applications: applications,
          total_amount_requested: applications.sum(:requested_amount),
          total_amount_funded: applications.funded.sum(:requested_amount)
        }, status: :ok
      end

      def eligibility
        render json: {
          is_eligible: @service.eligible?,
          reasons: @service.eligibility_reasons
        }
      end

      def payment_dashboard
        applications = @business.funding_applications

        funded_app_json = ActiveModelSerializers::SerializableResource.new(
          applications.funded,
          each_serializer: FundingApplicationSerializer
        )

        render json: {
          total_amount_funded: applications.funded.sum(:requested_amount),
          total_amount_paid: @business.payments.sum(:amount),
          total_remaining_balance: @service.total_remaining_balance,
          total_paid_off_applications: applications.count(&:paid_off?),
          total_in_progress_applications: applications.count(&:in_progress?),
          funded_applications: funded_app_json
        }
      end

      def risk_profile
        render json: {
        business_id: @business.id,
        business_name: @business.name,
        risk_category: @service.risk_category,
        breakdown: @service.risk_breakdown,
        details: @service.business_risk_details
        }, status: :ok
      end

      private

      def set_business
        @business = Business.find(params[:id])
        @service = BusinessService.new(@business)
      end
    end
  end
end
