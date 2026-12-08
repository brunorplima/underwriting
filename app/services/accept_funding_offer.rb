class AcceptFundingOffer < ApplicationService
  NOT_PENDING_ERROR = 'Only pending offers can be accepted'.freeze

  Result = Data.define(:offer, :application, :error) do
    def success? = error.nil?
  end

  class NotPendingError < StandardError; end

  def call
    application.with_lock do
      offer.reload
      raise NotPendingError, NOT_PENDING_ERROR unless offer.pending?

      offer.update!(status: FundingOffer::ACCEPTED_STATUS)
      competing_offers.update_all(status: FundingOffer::DECLINED_STATUS)
      application.update!(
        status: FundingApplication::FUNDED_STATUS,
        requested_amount: offer.offered_amount
      )
    end

    result
  rescue NotPendingError => e
    result(error: e.message)
  rescue ActiveRecord::RecordInvalid => e
    result(error: e.record.errors.full_messages.first)
  end

  private

  attr_reader :offer

  def application
    @application ||= offer.funding_application
  end

  def competing_offers
    application.funding_offers.where.not(id: offer.id)
  end

  def result(error: nil)
    Result.new(offer:, application:, error:)
  end
end
