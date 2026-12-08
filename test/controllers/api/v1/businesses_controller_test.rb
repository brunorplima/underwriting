require "test_helper"

# Characterization tests for the business endpoints.
#
# They describe what the API returns today, through HTTP, so they stay valid while
# the logic behind these endpoints is refactored. Expected values are written as
# literals on purpose (not as references to service constants), so moving or
# renaming those constants cannot make a test pass by accident.
class Api::V1::BusinessesControllerTest < ActionDispatch::IntegrationTest
  OPERATION_FAIL = "Business must be in operation for at least 1 year".freeze
  REVENUE_FAIL = "Annual revenue must be at least $50,000".freeze
  APPLICATIONS_FAIL = "Business must not have more than 2 applications in ongoing process".freeze

  # Eligibility

  test "eligibility passes for an established business with enough revenue" do
    business = create_business(years_in_operation: 1, annual_revenue: 50_000)

    body = get_json("eligibility", business)

    assert_equal true, body["is_eligible"]
    assert_equal [], body["reasons"]
  end

  test "eligibility fails for a business with less than 1 year in operation" do
    body = get_json("eligibility", create_business(years_in_operation: 0))

    assert_equal false, body["is_eligible"]
    assert_equal [OPERATION_FAIL], body["reasons"]
  end

  test "eligibility fails for annual revenue below 50,000" do
    body = get_json("eligibility", create_business(annual_revenue: 49_999))

    assert_equal false, body["is_eligible"]
    assert_equal [REVENUE_FAIL], body["reasons"]
  end

  test "eligibility allows up to 2 pending or under review applications" do
    business = create_business
    add_application(business, status: "pending")
    add_application(business, status: "under_review")

    assert_equal true, get_json("eligibility", business)["is_eligible"]
  end

  test "eligibility fails with more than 2 pending or under review applications" do
    business = create_business
    add_application(business, status: "pending")
    add_application(business, status: "pending")
    add_application(business, status: "under_review")

    body = get_json("eligibility", business)

    assert_equal false, body["is_eligible"]
    assert_equal [APPLICATIONS_FAIL], body["reasons"]
  end

  test "eligibility does not count approved, declined or funded applications as ongoing" do
    business = create_business
    add_application(business, status: "pending")
    add_application(business, status: "pending")
    add_application(business, status: "approved")
    add_application(business, status: "declined")
    fund(business, 10_000)

    assert_equal true, get_json("eligibility", business)["is_eligible"]
  end

  test "eligibility lists every failed rule in order" do
    business = create_business(years_in_operation: 0, annual_revenue: 10_000)
    3.times { add_application(business, status: "pending") }

    body = get_json("eligibility", business)

    assert_equal false, body["is_eligible"]
    assert_equal [OPERATION_FAIL, REVENUE_FAIL, APPLICATIONS_FAIL], body["reasons"]
  end

  # Risk profile: years in operation score

  {
    0 => 0,
    1 => 5, 2 => 5,
    3 => 10, 4 => 10,
    5 => 20, 9 => 20,
    10 => 25, 30 => 25
  }.each do |years, expected_score|
    test "years in operation score is #{expected_score} for #{years} years" do
      business = create_business(years_in_operation: years)

      assert_equal expected_score, breakdown(business)["years_in_operation_score"]
    end
  end

  # Risk profile: annual revenue score

  {
    1 => 5, 49_999 => 5,
    50_000 => 10, 99_999 => 10,
    100_000 => 15, 249_999 => 15,
    250_000 => 20, 499_999 => 20,
    500_000 => 25, 5_000_000 => 25
  }.each do |revenue, expected_score|
    test "annual revenue score is #{expected_score} for revenue of #{revenue}" do
      business = create_business(annual_revenue: revenue)

      assert_equal expected_score, breakdown(business)["annual_revenue_score"]
    end
  end

  # Regression: the original if/elsif tiers left gaps between whole-dollar bounds
  # (<= 99_999 and >= 100_000), so a revenue like 99,999.50 matched no tier and fell
  # through to the best score (25). Fractional revenues must stay in the lower tier.
  [99_999.50, 99_999.995].each do |revenue|
    test "annual revenue score uses the lower tier for a revenue of #{revenue}" do
      business = create_business(annual_revenue: revenue)

      assert_equal 10, breakdown(business)["annual_revenue_score"]
    end
  end

  # Risk profile: payment history score

  test "payment history score is 15 when nothing has been funded" do
    business = create_business
    add_application(business, status: "pending")

    assert_equal 15, breakdown(business)["payment_history_score"]
  end

  test "payment history score is 30 when every funded application is paid off" do
    business = create_business
    fund(business, 10_000, paid: 10_000)

    assert_equal 30, breakdown(business)["payment_history_score"]
  end

  test "payment history score is proportional to paid off funded applications" do
    business = create_business
    fund(business, 10_000, paid: 10_000)
    fund(business, 10_000, paid: 2_000)

    assert_equal 15, breakdown(business)["payment_history_score"]
  end

  test "payment history score is 0 when no funded application is paid off" do
    business = create_business
    fund(business, 10_000)

    assert_equal 0, breakdown(business)["payment_history_score"]
  end

  # Risk profile: debt load score (outstanding balance / annual revenue)

  test "debt load score is 20 when there is no outstanding balance" do
    business = create_business(annual_revenue: 100_000)
    fund(business, 10_000, paid: 10_000)

    assert_equal 20, breakdown(business)["debt_load_score"]
  end

  {
    999 => 20,     # ratio 0.00999
    1_000 => 15,   # ratio 0.01
    20_000 => 15,  # ratio 0.20
    20_001 => 10,  # ratio 0.20001
    40_000 => 10,  # ratio 0.40
    40_001 => 5,   # ratio 0.40001
    60_000 => 5,   # ratio 0.60
    60_001 => 0    # ratio 0.60001
  }.each do |balance, expected_score|
    test "debt load score is #{expected_score} for a balance of #{balance} on 100,000 revenue" do
      business = create_business(annual_revenue: 100_000)
      fund(business, balance)

      assert_equal expected_score, breakdown(business)["debt_load_score"]
    end
  end

  test "debt load only counts the unpaid part of funded applications" do
    business = create_business(annual_revenue: 100_000)
    fund(business, 50_000, paid: 45_000) # 5,000 outstanding, ratio 0.05
    add_application(business, status: "approved", amount: 90_000)

    assert_equal 15, breakdown(business)["debt_load_score"]
  end

  # Risk profile: category

  # With no funded applications the payment history (15) and debt load (20)
  # scores are fixed, so the total is 35 + years score + revenue score.
  {
    [5, 500_000] => ["Low Risk", 80],
    [5, 250_000] => ["Medium Risk", 75],
    [3, 100_000] => ["Medium Risk", 60],
    [3, 50_000] => ["High Risk", 55],
    [0, 49_999] => ["High Risk", 40]
  }.each do |(years, revenue), (category, total)|
    test "risk category is #{category} for a total score of #{total}" do
      business = create_business(years_in_operation: years, annual_revenue: revenue)

      body = get_json("risk_profile", business)

      assert_equal total, body["breakdown"].values.sum
      assert_equal category, body["risk_category"]
    end
  end

  test "risk category is Very High Risk below a total score of 40" do
    business = create_business(years_in_operation: 0, annual_revenue: 49_999)
    fund(business, 40_000) # payment history 0, debt load 0: total 5

    body = get_json("risk_profile", business)

    assert_equal 5, body["breakdown"].values.sum
    assert_equal "Very High Risk", body["risk_category"]
  end

  test "risk profile returns the business identity and portfolio details" do
    business = create_business(name: "Acme Freight", years_in_operation: 7, annual_revenue: 200_000)
    fund(business, 10_000, paid: 10_000)
    fund(business, 20_000, paid: 5_000)
    add_application(business, status: "pending", amount: 99_000)

    body = get_json("risk_profile", business)

    assert_equal business.id, body["business_id"]
    assert_equal "Acme Freight", body["business_name"]
    assert_equal(
      {
        "years_in_operation" => 7,
        "annual_revenue" => "200000.0",
        "funded_applications" => 2,
        "paid_off_applications" => 1,
        "total_remaining_balance" => "15000.0"
      },
      body["details"]
    )
  end

  # Payment dashboard

  test "payment dashboard responds for a business with non-funded applications" do
    business = create_business
    add_application(business, status: "pending")
    add_application(business, status: "approved")

    body = get_json("payment_dashboard", business)

    assert_equal "0.0", body["total_amount_funded"]
    assert_equal "0.0", body["total_remaining_balance"]
    assert_equal 0, body["total_paid_off_applications"]
    assert_equal 0, body["total_in_progress_applications"]
    assert_equal [], body["funded_applications"]
  end

  test "payment dashboard totals funded amounts, payments and remaining balance" do
    business = create_business
    fund(business, 10_000, paid: 10_000)
    fund(business, 20_000, paid: 5_000)
    fund(business, 5_000)
    add_application(business, status: "pending", amount: 99_000)

    body = get_json("payment_dashboard", business)

    assert_equal "35000.0", body["total_amount_funded"]
    assert_equal "15000.0", body["total_amount_paid"]
    assert_equal "20000.0", body["total_remaining_balance"]
    assert_equal 1, body["total_paid_off_applications"]
    assert_equal 1, body["total_in_progress_applications"]
    assert_equal 3, body["funded_applications"].size
    assert_equal(
      %w[paid_off in_progress no_payments],
      body["funded_applications"].map { |application| application["payment_status"] }
    )
  end

  # Index and show

  BUSINESS_KEYS = %w[id name email annual_revenue years_in_operation industry created_at updated_at].freeze

  test "index lists every business" do
    business = create_business(name: "Listed Business")

    get "/api/v1/businesses"

    assert_response :ok
    body = JSON.parse(response.body)
    assert_equal Business.count, body.size
    listed = body.find { |entry| entry["id"] == business.id }
    assert_equal BUSINESS_KEYS, listed.keys
    assert_equal "Listed Business", listed["name"]
  end

  test "show returns the business" do
    business = create_business(annual_revenue: 200_000, years_in_operation: 7)

    get "/api/v1/businesses/#{business.id}"

    assert_response :ok
    body = JSON.parse(response.body)
    assert_equal BUSINESS_KEYS, body.keys
    assert_equal business.id, body["id"]
    assert_equal "200000.0", body["annual_revenue"]
    assert_equal 7, body["years_in_operation"]
  end

  test "show responds 404 for a business that does not exist" do
    get "/api/v1/businesses/0"

    assert_response :not_found
  end

  # Summary

  test "summary lists every application with the requested and funded totals" do
    business = create_business
    funded = fund(business, 10_000, paid: 4_000)
    pending = add_application(business, status: "pending", amount: 5_000)
    declined = add_application(business, status: "declined", amount: 20_000)

    body = get_json("summary", business)

    assert_equal %w[funding_applications total_amount_requested total_amount_funded], body.keys
    assert_equal [funded.id, pending.id, declined.id].sort, body["funding_applications"].map { |application| application["id"] }.sort
    assert_equal "35000.0", body["total_amount_requested"] # every status, declined included
    assert_equal "10000.0", body["total_amount_funded"]    # funded only
  end

  test "summary applications are plain records, without the payment status" do
    business = create_business
    fund(business, 10_000)

    application = get_json("summary", business)["funding_applications"].first

    assert_equal(
      %w[id business_id requested_amount status purpose submitted_at created_at updated_at],
      application.keys
    )
  end

  test "summary of a business without applications has zero totals" do
    assert_equal(
      { "funding_applications" => [], "total_amount_requested" => "0.0", "total_amount_funded" => "0.0" },
      get_json("summary", create_business)
    )
  end

  test "summary leaves out other businesses' applications" do
    business = create_business
    add_application(business, status: "pending", amount: 5_000)
    add_application(create_business, status: "pending", amount: 70_000)

    body = get_json("summary", business)

    assert_equal 1, body["funding_applications"].size
    assert_equal "5000.0", body["total_amount_requested"]
  end

  test "summary responds 404 for a business that does not exist" do
    get "/api/v1/businesses/0/summary"

    assert_response :not_found
  end

  private

  def get_json(endpoint, business)
    get "/api/v1/businesses/#{business.id}/#{endpoint}"
    assert_response :ok
    JSON.parse(response.body)
  end

  def breakdown(business)
    get_json("risk_profile", business)["breakdown"]
  end

  def create_business(**attributes)
    Business.create!(
      {
        name: "Test Business",
        email: "owner@example.com",
        annual_revenue: 150_000,
        years_in_operation: 5,
        industry: "Logistics"
      }.merge(attributes)
    )
  end

  def add_application(business, status:, amount: 10_000)
    business.funding_applications.create!(
      requested_amount: amount,
      status: status,
      purpose: "Working capital",
      submitted_at: 1.month.ago
    )
  end

  def fund(business, amount, paid: 0)
    add_application(business, status: "funded", amount: amount).tap do |application|
      next if paid.zero?

      application.payments.create!(
        amount: paid,
        payment_date: 1.week.ago.to_date,
        payment_method: "ach",
        reference_number: "REF-#{SecureRandom.hex(6)}"
      )
    end
  end
end
