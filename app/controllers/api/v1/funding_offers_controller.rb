class Api::V1::FundingOffersController < ApplicationController
  before_action :set_offer, only: [:show, :accept, :decline, :payment_schedule]

  def show
    render json: @offer.as_json(only: [:id, :status]), status: :ok
  end

  def accept
    result = AcceptFundingOffer.call(offer: @offer)

    unless result.success?
      render json: { error: result.error }, status: :unprocessable_content
      return
    end

    render json: {
      message: 'Offer accepted successfully',
      offer: result.offer.as_json(except: [:created_at, :updated_at, :expires_at]),
      application: result.application.as_json(only: [:id, :status, :requested_amount])
    }, status: :ok
  end

  def decline
    unless @offer.pending?
      render json: { error: 'Only pending offers can be declined' }, status: :unprocessable_content
      return
    end

    @offer.update(status: FundingOffer::DECLINED_STATUS)
    render json: {
      message: 'Offer declined successfully',
      offer: @offer.as_json(only: [:id, :status])
    }, status: :ok
  end

  def payment_schedule
    unless @offer.accepted?
      render json: {
        error: 'Payment schedule only available for accepted offers'
      }, status: :unprocessable_content
      return
    end

    render json: {
      offer_id: @offer.id,
      total_payback: @offer.total_payback,
      weekly_payment: @offer.weekly_payment,
      schedule: @offer.payment_schedule
    }, status: :ok
  end

  private

  def offer_params
    params.permit(:id)
  end

  def set_offer
    @offer = FundingOffer.find offer_params[:id]
  end
end
