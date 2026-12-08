require "test_helper"

class AcceptFundingOfferTest < ActiveSupport::TestCase
  setup do
    business = Business.create!(
      name: "Test Business",
      email: "owner@example.com",
      annual_revenue: 150_000,
      years_in_operation: 5,
      industry: "Logistics"
    )
    @application = add_application(business, requested_amount: 40_000)
    @offer = create_offer(@application, offered_amount: 30_000)
    @competing_offer = create_offer(@application, offered_amount: 25_000)
    @unrelated_offer = create_offer(add_application(business, requested_amount: 10_000), offered_amount: 10_000)
  end

  # Success

  test "accepts the offer" do
    result = AcceptFundingOffer.call(offer: @offer)

    assert result.success?
    assert_nil result.error
    assert_equal "accepted", @offer.reload.status
  end

  test "declines the other offers on the same application" do
    AcceptFundingOffer.call(offer: @offer)

    assert_equal "declined", @competing_offer.reload.status
  end

  test "leaves offers on other applications untouched" do
    AcceptFundingOffer.call(offer: @offer)

    assert_equal "pending", @unrelated_offer.reload.status
  end

  test "funds the application with the offered amount" do
    AcceptFundingOffer.call(offer: @offer)

    @application.reload
    assert_equal "funded", @application.status
    assert_equal 30_000, @application.requested_amount
  end

  test "result carries the accepted offer and the funded application" do
    result = AcceptFundingOffer.call(offer: @offer)

    assert_equal @offer, result.offer
    assert_equal "accepted", result.offer.status
    assert_equal @application, result.application
    assert_equal "funded", result.application.status
  end

  # Offer not pending

  %w[accepted declined expired].each do |status|
    test "fails without changing anything when the offer is #{status}" do
      @offer.update!(status: status)

      result = AcceptFundingOffer.call(offer: @offer)

      assert_not result.success?
      assert_equal "Only pending offers can be accepted", result.error
      assert_equal status, @offer.reload.status
      assert_equal "pending", @competing_offer.reload.status
      assert_equal "approved", @application.reload.status
    end
  end

  test "checks the offer status in the database, not the copy it was given" do
    stale_copy = FundingOffer.find(@offer.id)
    @offer.update!(status: "declined") # e.g. declined by another request meanwhile

    result = AcceptFundingOffer.call(offer: stale_copy)

    assert_equal "Only pending offers can be accepted", result.error
    assert_equal "declined", @offer.reload.status
    assert_equal "approved", @application.reload.status
  end

  # Rollback

  test "rolls everything back when the application cannot be funded" do
    @application.update_column(:purpose, nil) # the application no longer passes validation

    result = AcceptFundingOffer.call(offer: @offer)

    assert_not result.success?
    assert_equal "Purpose can't be blank", result.error
    assert_equal "pending", @offer.reload.status
    assert_equal "pending", @competing_offer.reload.status
    @application.reload
    assert_equal "approved", @application.status
    assert_equal 40_000, @application.requested_amount
  end

  test "rolls everything back when the offer cannot be saved" do
    @offer.update_column(:weekly_payment, nil) # the offer no longer passes validation

    result = AcceptFundingOffer.call(offer: @offer)

    assert_not result.success?
    assert_equal "Weekly payment is not a number", result.error
    assert_equal "pending", @offer.reload.status
    assert_equal "pending", @competing_offer.reload.status
    assert_equal "approved", @application.reload.status
  end

  test "AcceptFundingOffer cannot be instantiated directly" do
    assert_raises(NoMethodError) { AcceptFundingOffer.new(offer: @offer) }
  end

  private

  def add_application(business, requested_amount:)
    business.funding_applications.create!(
      requested_amount: requested_amount,
      status: "approved",
      purpose: "Working capital",
      submitted_at: 1.week.ago
    )
  end

  def create_offer(application, offered_amount:)
    application.funding_offers.create!(
      offered_amount: offered_amount,
      factor_rate: 1.25,
      term_weeks: 26,
      total_payback: offered_amount * 1.25,
      weekly_payment: (offered_amount * 1.25 / 26).round(2)
    )
  end
end
