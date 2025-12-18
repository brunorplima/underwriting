class FundingApplicationService
  FACTOR_RATE_INVALID_MESSAGE = 'Factor rate must be between 1.10 and 1.50'.freeze
  TERM_WEEKS_INVALID_MESSAGE = 'Term weeks must be between 12 and 52'.freeze
  OFFERED_AMOUNT_INVALID_MESSAGE = 'Offered amount must be greater than 0'.freeze

  def initialize(application)
    @application = application
  end

  def payment_exceeds_balance(amount)
    amount > @application.balance
  end

  def validate_offer_params(params)
    return FACTOR_RATE_INVALID_MESSAGE if params[:factor_rate] < 1.1 || params[:factor_rate] > 1.5
    return TERM_WEEKS_INVALID_MESSAGE if params[:term_weeks] < 12 || params[:term_weeks] > 52
    return OFFERED_AMOUNT_INVALID_MESSAGE if params[:offered_amount] <= 0
    ''
  end
end