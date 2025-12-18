class Api::V1::FundingOffersController < ApplicationController
  before_action :set_offer, only: [:show, :accept, :decline, :payment_schedule]

  def show
    render json: @offer.as_json(only: [:id, :status]), status: :ok
  end

  def accept
    unless @offer.pending?
      render json: { error: 'Only pending offers can be accepted' }, status: :unprocessable_entity
      return
    end

    @offer.status = FundingOffer::ACCEPTED_STATUS
    application = @offer.funding_application
    application.status = FundingApplication::FUNDED_STATUS
    application.requested_amount = @offer.offered_amount
    other_offers = application.funding_offers.where.not(id: @offer.id)
    
    unless @offer.save
      render json: { error: @offer.errors.full_messages.first }, status: :unprocessable_entity
      return
    end
    
    other_offers.update_all(status: FundingOffer::DECLINED_STATUS)
    unless application.save
      render json: { error: application.errors.full_messages.first }, status: :unprocessable_entity
      return
    end

    render json: {
      message: 'Offer accepted successfully',
      offer: @offer.as_json(except: [:created_at, :updated_at, :expires_at]),
      application: application.as_json(only: [:id, :status, :requested_amount])
    }, status: :ok
  end

  def decline
    unless @offer.pending?
      render json: { error: 'Only pending offers can be declined' }, status: :unprocessable_entity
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
      }, status: :unprocessable_entity
      return
    end

    render json: {
      offer_id: @offer.id,
      total_payback: @offer.total_payback,
      weekly_payment: @offer.weekly_payment,
      schedule: @service.schedule
    }, status: :ok
  end

  private

  def offer_params
    params.permit(:id)
  end

  def set_offer
    @offer = FundingOffer.find offer_params[:id]
    @service = FundingOfferService.new(@offer)
  end
end
