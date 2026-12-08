require "test_helper"

# Characterization tests for the funding application endpoints.
#
# They describe what the API returns today, through HTTP, so they stay valid while
# FundingApplicationService and the offer math in this controller are refactored.
# Tests marked "Current behaviour" pin down responses that look like bugs, so a
# change to them is a deliberate decision rather than an accident.
class Api::V1::FundingApplicationsControllerTest < ActionDispatch::IntegrationTest
  URL = "/api/v1/funding_applications".freeze

  SERIALIZED_KEYS = %w[
    id purpose requested_amount status submitted_at created_at updated_at business_id payment_status
  ].freeze

  setup do
    business = Business.create!(
      name: "Test Business",
      email: "owner@example.com",
      annual_revenue: 150_000,
      years_in_operation: 5,
      industry: "Logistics"
    )
    @funded = business.funding_applications.create!(
      requested_amount: 10_000, status: "funded", purpose: "Working capital", submitted_at: 1.week.ago
    )
    @approved = business.funding_applications.create!(
      requested_amount: 10_000, status: "approved", purpose: "Inventory", submitted_at: 1.week.ago
    )
    @first_payment = @funded.payments.create!(
      amount: 4_000, payment_date: Date.new(2026, 1, 1), payment_method: "ach", reference_number: "REF-1"
    )
  end

  # Index

  test "index lists every application when no status is given" do
    body = get_json(URL)

    assert_equal FundingApplication.count, body.size
    assert_includes body.map { |application| application["id"] }, @funded.id
    assert_includes body.map { |application| application["id"] }, @approved.id
  end

  test "index only lists applications with the given status" do
    body = get_json("#{URL}?status=funded")

    assert_equal ["funded"], body.map { |application| application["status"] }.uniq
    assert_includes body.map { |application| application["id"] }, @funded.id
    assert_not_includes body.map { |application| application["id"] }, @approved.id
  end

  test "index ignores an unknown status and lists every application" do
    assert_equal FundingApplication.count, get_json("#{URL}?status=paid").size
  end

  # Show

  test "show returns the serialized application with its payment status" do
    body = get_json("#{URL}/#{@funded.id}")

    assert_response :ok
    assert_equal SERIALIZED_KEYS, body.keys
    assert_equal @funded.id, body["id"]
    assert_equal "10000.0", body["requested_amount"]
    assert_equal "in_progress", body["payment_status"]
  end

  test "show responds 404 for an application that does not exist" do
    get "#{URL}/0"

    assert_response :not_found
  end

  # Payment status

  test "payment status of a funded application shows the amounts and the payments made" do
    body = get_json("#{URL}/#{@funded.id}/payment_status")

    assert_response :ok
    assert_equal @funded.id, body["application_details"]["id"]
    assert_equal "10000.0", body["amount_funded"]
    assert_equal "4000.0", body["paid_amount"]
    assert_equal "6000.0", body["balance"]
    assert_equal "in_progress", body["payment_status"]
    assert_equal [@first_payment.id], body["payments_made"].map { |payment| payment["id"] }
  end

  test "payment status of an application that is not funded has no balance or status" do
    body = get_json("#{URL}/#{@approved.id}/payment_status")

    assert_equal "0.0", body["paid_amount"]
    assert_nil body["balance"]
    assert_nil body["payment_status"]
    assert_equal [], body["payments_made"]
  end

  # Payments

  test "a valid payment is recorded and returned" do
    post_json("#{URL}/#{@funded.id}/payments",
      amount: 1_000, payment_method: "wire", reference_number: "REF-2", payment_date: "2026-02-01")

    assert_response :created
    body = JSON.parse(response.body)
    assert_equal "Payment submitted with success", body["message"]
    assert_equal "1000.0", body["payment"]["amount"]
    assert_equal "2026-02-01", body["payment"]["payment_date"]
    assert_equal "wire", body["payment"]["payment_method"]
    assert_equal 5_000, @funded.reload.balance
  end

  test "a payment without a date is dated today" do
    travel_to Time.zone.local(2026, 3, 10, 12) do
      post_json("#{URL}/#{@funded.id}/payments", amount: 1_000, payment_method: "wire", reference_number: "REF-2")
    end

    assert_response :created
    assert_equal "2026-03-10", JSON.parse(response.body)["payment"]["payment_date"]
  end

  test "a payment that pays off the exact balance is accepted" do
    post_json("#{URL}/#{@funded.id}/payments", amount: 6_000, payment_method: "ach", reference_number: "REF-2")

    assert_response :created
    assert_equal "paid_off", @funded.reload.payment_status
  end

  test "a payment larger than the balance is rejected" do
    assert_no_payment_recorded do
      post_json("#{URL}/#{@funded.id}/payments", amount: 6_000.01, payment_method: "ach", reference_number: "REF-2")
    end

    assert_response :unprocessable_content
    assert_equal({ "error" => "The payment amount exceeds the application balance" }, JSON.parse(response.body))
  end

  test "a payment to an application that is not funded is rejected" do
    assert_no_payment_recorded do
      post_json("#{URL}/#{@approved.id}/payments", amount: 10, payment_method: "ach", reference_number: "REF-2")
    end

    assert_response :unprocessable_content
    assert_equal({ "error" => "Cannot submit payments to a non-funded application" }, JSON.parse(response.body))
  end

  test "a payment that fails validation is rejected with the first error" do
    assert_no_payment_recorded do
      post_json("#{URL}/#{@funded.id}/payments", amount: 0, payment_method: "ach", reference_number: "REF-2")
    end

    assert_response :unprocessable_content
    assert_equal({ "error" => "Amount must be greater than 0" }, JSON.parse(response.body))
  end

  test "a payment reusing a reference number is rejected" do
    assert_no_payment_recorded do
      post_json("#{URL}/#{@funded.id}/payments", amount: 10, payment_method: "ach", reference_number: "REF-1")
    end

    assert_response :unprocessable_content
    assert_equal({ "error" => "Reference number has already been taken" }, JSON.parse(response.body))
  end

  %i[amount payment_method reference_number].each do |missing|
    test "a payment without #{missing} responds 400" do
      params = { amount: 10, payment_method: "ach", reference_number: "REF-2" }.except(missing)

      assert_no_payment_recorded { post_json("#{URL}/#{@funded.id}/payments", **params) }

      assert_response :bad_request
    end
  end

  test "a payment with an unknown payment method responds 400" do
    assert_no_payment_recorded do
      post_json("#{URL}/#{@funded.id}/payments", amount: 10, payment_method: "cash", reference_number: "REF-2")
    end

    assert_response :bad_request
  end

  test "a form-encoded payment, with the amount as a string, is recorded" do
    post "#{URL}/#{@funded.id}/payments", params: { amount: "10.50", payment_method: "ach", reference_number: "REF-2" }

    assert_response :created
    assert_equal "10.5", JSON.parse(response.body)["payment"]["amount"]
    assert_equal BigDecimal("5989.50"), @funded.reload.balance
  end

  test "a form-encoded payment larger than the balance is rejected" do
    assert_no_payment_recorded do
      post "#{URL}/#{@funded.id}/payments", params: { amount: "6000.01", payment_method: "ach", reference_number: "REF-2" }
    end

    assert_response :unprocessable_content
  end

  test "a payment amount that is not a number responds 400" do
    assert_no_payment_recorded do
      post_json("#{URL}/#{@funded.id}/payments", amount: "ten", payment_method: "ach", reference_number: "REF-2")
    end

    assert_response :bad_request
  end

  # Offers

  test "an approved application gets a pending offer with the payback worked out" do
    assert_difference -> { @approved.funding_offers.count }, 1 do
      post_json("#{URL}/#{@approved.id}/offers", offered_amount: 20_000, factor_rate: 1.2, term_weeks: 12)
    end

    assert_response :created
    body = JSON.parse(response.body)
    assert_equal @approved.id, body["funding_application_id"]
    assert_equal "20000.0", body["offered_amount"]
    assert_equal "1.2", body["factor_rate"]
    assert_equal 12, body["term_weeks"]
    assert_equal "24000.0", body["total_payback"]
    assert_equal "2000.0", body["weekly_payment"]
    assert_equal "pending", body["status"]
  end

  # Current behaviour: the weekly payment is not rounded to cents.
  test "an offer's weekly payment keeps every decimal of the division" do
    post_json("#{URL}/#{@approved.id}/offers", offered_amount: 30_000, factor_rate: 1.25, term_weeks: 26)

    body = JSON.parse(response.body)
    assert_equal "37500.0", body["total_payback"]
    assert_equal "1442.307692307692", body["weekly_payment"]
  end

  test "an offer expires 14 days after it is made" do
    travel_to Time.zone.local(2026, 3, 10, 12) do
      post_json("#{URL}/#{@approved.id}/offers", offered_amount: 20_000, factor_rate: 1.2, term_weeks: 12)
    end

    assert_equal Time.zone.local(2026, 3, 24, 12), Time.zone.parse(JSON.parse(response.body)["expires_at"])
  end

  {
    { factor_rate: 1.6 } => "Factor rate must be between 1.10 and 1.50",
    { term_weeks: 53 } => "Term weeks must be between 12 and 52",
    { offered_amount: 0 } => "Offered amount must be greater than 0"
  }.each do |change, message|
    test "an offer with #{change.keys.first} of #{change.values.first} responds 400" do
      assert_no_difference -> { FundingOffer.count } do
        post_json("#{URL}/#{@approved.id}/offers", **{ offered_amount: 20_000, factor_rate: 1.2, term_weeks: 12 }.merge(change))
      end

      assert_response :bad_request
      assert_equal({ "error" => message }, JSON.parse(response.body))
    end
  end

  test "an application that is not approved cannot get an offer" do
    assert_no_difference -> { FundingOffer.count } do
      post_json("#{URL}/#{@funded.id}/offers", offered_amount: 20_000, factor_rate: 1.2, term_weeks: 12)
    end

    assert_response :unprocessable_content
    assert_equal({ "error" => "Only approved applications can receive offers" }, JSON.parse(response.body))
  end

  test "offer params are checked before the application status" do
    post_json("#{URL}/#{@funded.id}/offers", offered_amount: 20_000, factor_rate: 1.6, term_weeks: 12)

    assert_response :bad_request
  end

  %i[offered_amount factor_rate term_weeks].each do |missing|
    test "an offer without #{missing} responds 400" do
      params = { offered_amount: 20_000, factor_rate: 1.2, term_weeks: 12 }.except(missing)

      assert_no_difference(-> { FundingOffer.count }) { post_json("#{URL}/#{@approved.id}/offers", **params) }

      assert_response :bad_request
    end
  end

  test "an offer for an application that does not exist responds 404" do
    post_json("#{URL}/0/offers", offered_amount: 20_000, factor_rate: 1.2, term_weeks: 12)

    assert_response :not_found
  end

  test "a form-encoded offer, with the terms as strings, is created" do
    post "#{URL}/#{@approved.id}/offers", params: { offered_amount: "20000", factor_rate: "1.2", term_weeks: "12" }

    assert_response :created
    body = JSON.parse(response.body)
    assert_equal "24000.0", body["total_payback"]
    assert_equal "2000.0", body["weekly_payment"]
  end

  test "form-encoded offer terms are validated like JSON ones" do
    post "#{URL}/#{@approved.id}/offers", params: { offered_amount: "20000", factor_rate: "1.6", term_weeks: "12" }

    assert_response :bad_request
    assert_equal({ "error" => "Factor rate must be between 1.10 and 1.50" }, JSON.parse(response.body))
  end

  {
    offered_amount: "lots",
    factor_rate: "high",
    term_weeks: "12.5"
  }.each do |name, value|
    test "an offer with a #{name} of #{value.inspect} responds 400" do
      params = { offered_amount: 20_000, factor_rate: 1.2, term_weeks: 12 }.merge(name => value)

      assert_no_difference(-> { FundingOffer.count }) { post_json("#{URL}/#{@approved.id}/offers", **params) }

      assert_response :bad_request
    end
  end

  private

  def get_json(path)
    get path
    JSON.parse(response.body)
  end

  def post_json(path, **params)
    post path, params: params, as: :json
  end

  def assert_no_payment_recorded(&block)
    assert_no_difference(-> { Payment.count }, &block)
  end
end
