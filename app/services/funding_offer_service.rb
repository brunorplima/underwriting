class FundingOfferService
  def initialize(offer)
    @offer = offer
  end

  def schedule
    remaining_balance = @offer.total_payback
    today = Date.today
    (1..@offer.term_weeks).map do |i|
      offset_days = (i - 1) * 7
      remaining_balance -= @offer.weekly_payment
      {
        week: i,
        payment_date: today + offset_days,
        payment_amount: @offer.weekly_payment,
        remaining_balance: remaining_balance
      }
    end
  end
end