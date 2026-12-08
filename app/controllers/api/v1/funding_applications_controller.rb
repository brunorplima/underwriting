module Api
  module V1
    class FundingApplicationsController < ApplicationController
      before_action :set_funding_application, only: [:show, :payment_status, :payments, :offers]
      before_action :set_service, only: [:payments, :offers]
      before_action :validate_payment_params, only: [:payments]
      before_action :offer_params_presence, only: [:offers]

      def index
        if fun_app_params[:status] && FundingApplication::STATUSES.include?(fun_app_params[:status])
          @applications = FundingApplication.with_status(fun_app_params[:status])
        else
          @applications = FundingApplication.all
        end
        render json: @applications
      end

      def show
        render json: @application
      end

      def payment_status
        render json: {
          application_details: @application,
          amount_funded: @application.requested_amount,
          paid_amount: @application.payments.sum(:amount),
          balance: @application.balance,
          payment_status: @application.payment_status,
          payments_made: @application.payments
        }
      end

      def payments
        if @application.status != FundingApplication::FUNDED_STATUS
          render json: { error: 'Cannot submit payments to a non-funded application' }, status: :unprocessable_content
          return
        end

        if @service.payment_exceeds_balance(payment_params[:amount])
          render json: { error: 'The payment amount exceeds the application balance' }, status: :unprocessable_content
          return
        end

        payment = @application.payments.create(
          amount: payment_params[:amount],
          payment_date: payment_params[:payment_date] || Time.now,
          payment_method: payment_params[:payment_method],
          reference_number: payment_params[:reference_number]
        )

        if payment.persisted?
          render json: {
            message: 'Payment submitted with success',
            payment: payment
          }, status: :created
        else
          render json: { error: payment.errors.full_messages.first }, status: :unprocessable_content
        end
      end

      def offers
        error_message = @service.validate_offer_params(params)
        if error_message.present?
          render json: { error: error_message }, status: :bad_request
          return
        end

        unless @application.approved?
          render json: { error: 'Only approved applications can receive offers' }, status: :unprocessable_content
          return
        end

        total_payback = params[:offered_amount] * params[:factor_rate]
        weekly_payment = total_payback / params[:term_weeks]

        offer = @application.funding_offers.create(
          offered_amount: params[:offered_amount],
          factor_rate: params[:factor_rate],
          term_weeks: params[:term_weeks],
          weekly_payment: weekly_payment,
          total_payback: total_payback
        )

        render json: offer, status: :created if offer.persisted?
        render json: { error: offer.errors.full_messages.first }, status: :unprocessable_content unless offer.persisted?
      end

      private

      def set_funding_application
        raise ActionController::ParameterMissing.new(:id) if fun_app_params[:id].blank? 
        @application = FundingApplication.find(fun_app_params[:id])
      end

      def set_service
        @service = FundingApplicationService.new(@application)
      end

      def fun_app_params
        params.permit(:id, :status, :amount, :payment_date, :payment_method, :reference_number)
      end

      def payment_params
        params.permit(:id, :amount, :payment_date, :payment_method, :reference_number)
      end

      def offer_params
        params.permit(:offered_amount, :factor_rate, :term_weeks)
      end

      def validate_payment_params
        raise ActionController::ParameterMissing.new(:amount) if payment_params[:amount].blank?
        raise ActionController::ParameterMissing.new(:reference_number) if payment_params[:reference_number].blank?
        raise ActionController::ParameterMissing.new(:payment_method) if payment_params[:payment_method].blank?
        unless Payment::PAYMENT_METHODS.include?(payment_params[:payment_method])
            raise ActionController::BadRequest, "Invalid payment method. Must be one of #{Payment::PAYMENT_METHODS.join(', ')}"
        end
      end

      def offer_params_presence
        raise ActionController::ParameterMissing.new(:offered_amount) if offer_params[:offered_amount].blank?
        raise ActionController::ParameterMissing.new(:factor_rate) if offer_params[:factor_rate].blank?
        raise ActionController::ParameterMissing.new(:term_weeks) if offer_params[:term_weeks].blank?
      end
    end
  end
end
