require "test_helper"

class FundingApplicationServiceTest < ActiveSupport::TestCase
  FACTOR_RATE_ERROR = "Factor rate must be between 1.10 and 1.50".freeze
  TERM_WEEKS_ERROR = "Term weeks must be between 12 and 52".freeze
  OFFERED_AMOUNT_ERROR = "Offered amount must be greater than 0".freeze

  VALID_OFFER = { offered_amount: 20_000, factor_rate: 1.2, term_weeks: 26 }.freeze

  # validate_offer_params (only reads the params: an unsaved application is enough)

  test "valid offer params return an empty message" do
    assert_equal "", validate(VALID_OFFER)
  end

  { 1.1 => "", 1.5 => "", 1.09 => FACTOR_RATE_ERROR, 1.51 => FACTOR_RATE_ERROR }.each do |rate, message|
    test "factor rate of #{rate} gives #{message.empty? ? 'no error' : 'an error'}" do
      assert_equal message, validate(VALID_OFFER.merge(factor_rate: rate))
    end
  end

  { 12 => "", 52 => "", 11 => TERM_WEEKS_ERROR, 53 => TERM_WEEKS_ERROR }.each do |weeks, message|
    test "term of #{weeks} weeks gives #{message.empty? ? 'no error' : 'an error'}" do
      assert_equal message, validate(VALID_OFFER.merge(term_weeks: weeks))
    end
  end

  { 0.01 => "", 0 => OFFERED_AMOUNT_ERROR, -100 => OFFERED_AMOUNT_ERROR }.each do |amount, message|
    test "offered amount of #{amount} gives #{message.empty? ? 'no error' : 'an error'}" do
      assert_equal message, validate(VALID_OFFER.merge(offered_amount: amount))
    end
  end

  test "reports only the first problem: factor rate, then term, then amount" do
    assert_equal FACTOR_RATE_ERROR, validate(factor_rate: 2, term_weeks: 1, offered_amount: 0)
    assert_equal TERM_WEEKS_ERROR, validate(factor_rate: 1.2, term_weeks: 1, offered_amount: 0)
  end

  # payment_exceeds_balance

  test "a payment exceeds the balance only when it is larger than it" do
    service = FundingApplicationService.new(funded_application(requested_amount: 10_000, paid: 4_000))

    assert service.payment_exceeds_balance(6_000.01)
    assert_not service.payment_exceeds_balance(6_000)
    assert_not service.payment_exceeds_balance(1)
  end

  private

  def validate(params)
    FundingApplicationService.new(FundingApplication.new).validate_offer_params(params)
  end

  def funded_application(requested_amount:, paid:)
    business = Business.create!(
      name: "Test Business",
      email: "owner@example.com",
      annual_revenue: 150_000,
      years_in_operation: 5,
      industry: "Logistics"
    )
    business.funding_applications.create!(
      requested_amount: requested_amount,
      status: "funded",
      purpose: "Working capital",
      submitted_at: 1.week.ago
    ).tap do |application|
      application.payments.create!(
        amount: paid,
        payment_date: 1.week.ago.to_date,
        payment_method: "ach",
        reference_number: "REF-#{SecureRandom.hex(6)}"
      )
    end
  end
end
