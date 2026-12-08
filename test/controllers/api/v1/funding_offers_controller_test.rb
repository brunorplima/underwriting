require "test_helper"

class Api::V1::FundingOffersControllerTest < ActionDispatch::IntegrationTest
  setup do
    business = Business.create!(
      name: "Test Business",
      email: "owner@example.com",
      annual_revenue: 150_000,
      years_in_operation: 5,
      industry: "Logistics"
    )
    @application = business.funding_applications.create!(
      requested_amount: 40_000,
      status: "approved",
      purpose: "Working capital",
      submitted_at: 1.week.ago
    )
    @offer = create_offer(@application, offered_amount: 30_000)
    @competing_offer = create_offer(@application, offered_amount: 25_000)

    other_application = business.funding_applications.create!(
      requested_amount: 10_000,
      status: "approved",
      purpose: "Inventory",
      submitted_at: 1.week.ago
    )
    @unrelated_offer = create_offer(other_application, offered_amount: 10_000)
  end

  # Show

  test "show returns only the offer's id and status" do
    @offer.update!(status: "accepted")

    get "/api/v1/funding_offers/#{@offer.id}"

    assert_response :ok
    assert_equal({ "id" => @offer.id, "status" => "accepted" }, JSON.parse(response.body))
  end

  test "show responds 404 for an offer that does not exist" do
    get "/api/v1/funding_offers/0"

    assert_response :not_found
  end

  # Accept

  test "accepting an offer accepts it, declines competing offers and funds the application" do
    put "/api/v1/funding_offers/#{@offer.id}/accept"

    assert_response :ok
    assert_equal "accepted", @offer.reload.status
    assert_equal "declined", @competing_offer.reload.status
    assert_equal "funded", @application.reload.status
    assert_equal 30_000, @application.requested_amount
  end

  test "accepting an offer leaves offers of other applications untouched" do
    put "/api/v1/funding_offers/#{@offer.id}/accept"

    assert_equal "pending", @unrelated_offer.reload.status
  end

  test "accepting an offer responds with the offer and the funded application" do
    put "/api/v1/funding_offers/#{@offer.id}/accept"

    body = JSON.parse(response.body)
    assert_equal "Offer accepted successfully", body["message"]
    assert_equal @offer.id, body["offer"]["id"]
    assert_equal "accepted", body["offer"]["status"]
    assert_equal "30000.0", body["offer"]["offered_amount"]
    assert_not_includes body["offer"].keys, "created_at"
    assert_not_includes body["offer"].keys, "expires_at"
    assert_equal(
      { "id" => @application.id, "status" => "funded", "requested_amount" => "30000.0" },
      body["application"]
    )
  end

  test "accepting an offer that is not pending is rejected and changes nothing" do
    @offer.update!(status: "declined")

    put "/api/v1/funding_offers/#{@offer.id}/accept"

    assert_response :unprocessable_content
    assert_equal({ "error" => "Only pending offers can be accepted" }, JSON.parse(response.body))
    assert_equal "declined", @offer.reload.status
    assert_equal "pending", @competing_offer.reload.status
    assert_equal "approved", @application.reload.status
  end

  test "when funding the application fails, accepting rolls everything back" do
    @application.update_column(:purpose, nil) # the application can no longer be saved

    put "/api/v1/funding_offers/#{@offer.id}/accept"

    assert_response :unprocessable_content
    assert_equal({ "error" => "Purpose can't be blank" }, JSON.parse(response.body))
    assert_equal "pending", @offer.reload.status
    assert_equal "pending", @competing_offer.reload.status
    assert_equal "approved", @application.reload.status
    assert_equal 40_000, @application.requested_amount
  end

  test "accepting an offer that does not exist responds 404" do
    put "/api/v1/funding_offers/0/accept"

    assert_response :not_found
  end

  # Decline

  test "declining a pending offer declines only that offer" do
    put "/api/v1/funding_offers/#{@offer.id}/decline"

    assert_response :ok
    assert_equal(
      { "message" => "Offer declined successfully", "offer" => { "id" => @offer.id, "status" => "declined" } },
      JSON.parse(response.body)
    )
    assert_equal "declined", @offer.reload.status
    assert_equal "pending", @competing_offer.reload.status
    assert_equal "approved", @application.reload.status
  end

  test "declining an offer that is not pending is rejected" do
    @offer.update!(status: "accepted")

    put "/api/v1/funding_offers/#{@offer.id}/decline"

    assert_response :unprocessable_content
    assert_equal({ "error" => "Only pending offers can be declined" }, JSON.parse(response.body))
    assert_equal "accepted", @offer.reload.status
  end

  # Payment schedule

  test "payment schedule of an accepted offer lists every weekly payment" do
    offer = @application.funding_offers.create!(
      offered_amount: 20_000,
      factor_rate: 1.2,
      term_weeks: 12,
      total_payback: 24_000,
      weekly_payment: 2_000,
      status: "accepted"
    )

    travel_to Time.zone.local(2026, 1, 5, 12) do
      get "/api/v1/funding_offers/#{offer.id}/payment_schedule"
    end

    assert_response :ok
    body = JSON.parse(response.body)
    assert_equal offer.id, body["offer_id"]
    assert_equal "24000.0", body["total_payback"]
    assert_equal "2000.0", body["weekly_payment"]
    assert_equal 12, body["schedule"].size
    assert_equal(
      { "week" => 1, "payment_date" => "2026-01-05", "payment_amount" => "2000.0", "remaining_balance" => "22000.0" },
      body["schedule"].first
    )
    assert_equal(
      { "week" => 12, "payment_date" => "2026-03-23", "payment_amount" => "2000.0", "remaining_balance" => "0.0" },
      body["schedule"].last
    )
  end

  test "payment schedule is only available for accepted offers" do
    get "/api/v1/funding_offers/#{@offer.id}/payment_schedule"

    assert_response :unprocessable_content
    assert_equal(
      { "error" => "Payment schedule only available for accepted offers" },
      JSON.parse(response.body)
    )
  end

  private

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
