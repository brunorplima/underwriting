require "test_helper"

class RiskAssessmentTest < ActiveSupport::TestCase
  # Years in operation score (no database writes: an unsaved business is enough)

  {
    0 => 0,
    1 => 5, 2 => 5,
    3 => 10, 4 => 10,
    5 => 20, 9 => 20,
    10 => 25, 30 => 25
  }.each do |years, expected_score|
    test "years in operation score is #{expected_score} for #{years} years" do
      assert_equal expected_score, breakdown(Business.new(years_in_operation: years, annual_revenue: 150_000))[:years_in_operation_score]
    end
  end

  # Annual revenue score

  {
    1 => 5, 49_999 => 5, 49_999.99 => 5,
    50_000 => 10, 99_999 => 10, 99_999.50 => 10, 99_999.995 => 10,
    100_000 => 15, 249_999.99 => 15,
    250_000 => 20, 499_999.99 => 20,
    500_000 => 25, 5_000_000 => 25
  }.each do |revenue, expected_score|
    test "annual revenue score is #{expected_score} for revenue of #{revenue}" do
      assert_equal expected_score, breakdown(Business.new(years_in_operation: 5, annual_revenue: revenue))[:annual_revenue_score]
    end
  end

  # Payment history score

  test "payment history score is 15 when nothing has been funded" do
    business = create_business
    add_application(business, status: "pending")
    add_application(business, status: "approved")

    assert_equal 15, breakdown(business)[:payment_history_score]
  end

  test "payment history score is 30 when every funded application is paid off" do
    business = create_business
    fund(business, 10_000, paid: 10_000)
    fund(business, 5_000, paid: 5_000)

    assert_equal 30, breakdown(business)[:payment_history_score]
  end

  test "payment history score is proportional to the paid off share of funded applications" do
    business = create_business
    fund(business, 10_000, paid: 10_000)
    fund(business, 10_000, paid: 2_000)
    fund(business, 10_000)

    assert_in_delta 10.0, breakdown(business)[:payment_history_score]
  end

  test "payment history score is 0 when no funded application is paid off" do
    business = create_business
    fund(business, 10_000, paid: 9_999)

    assert_equal 0, breakdown(business)[:payment_history_score]
  end

  # Debt load score: outstanding balance on funded applications / annual revenue

  test "debt load score is 20 when nothing is outstanding" do
    business = create_business(annual_revenue: 100_000)
    fund(business, 10_000, paid: 10_000)

    assert_equal 20, breakdown(business)[:debt_load_score]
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

      assert_equal expected_score, breakdown(business)[:debt_load_score]
    end
  end

  test "debt load adds up the outstanding balance of every funded application" do
    business = create_business(annual_revenue: 100_000)
    fund(business, 15_000, paid: 5_000) # 10,000 outstanding
    fund(business, 15_000, paid: 4_999) # 10,001 outstanding: 20,001 in total, ratio 0.20001

    assert_equal 10, breakdown(business)[:debt_load_score]
  end

  test "debt load ignores amounts of applications that are not funded" do
    business = create_business(annual_revenue: 100_000)
    fund(business, 5_000) # ratio 0.05
    add_application(business, status: "approved", amount: 90_000)
    add_application(business, status: "pending", amount: 90_000)

    assert_equal 15, breakdown(business)[:debt_load_score]
  end

  test "debt load only subtracts payments made on funded applications" do
    business = create_business(annual_revenue: 100_000)
    fund(business, 30_000) # ratio 0.30
    declined = add_application(business, status: "declined", amount: 30_000)
    add_payment(declined, 25_000) # must not reduce the funded balance

    assert_equal 10, breakdown(business)[:debt_load_score]
  end

  # Risk category

  # With nothing funded, payment history (15) and debt load (20) are fixed,
  # so the total is 35 + years score + revenue score.
  {
    [5, 500_000] => ["Low Risk", 80],
    [5, 250_000] => ["Medium Risk", 75],
    [3, 100_000] => ["Medium Risk", 60],
    [3, 50_000] => ["High Risk", 55],
    [0, 49_999] => ["High Risk", 40]
  }.each do |(years, revenue), (category, total)|
    test "risk category is #{category} for a total score of #{total}" do
      result = RiskAssessment.call(business: Business.new(years_in_operation: years, annual_revenue: revenue))

      assert_equal total, result[:breakdown].values.sum
      assert_equal category, result[:risk_category]
    end
  end

  test "risk category is Very High Risk below a total score of 40" do
    business = create_business(years_in_operation: 0, annual_revenue: 49_999)
    fund(business, 40_000) # payment history 0, debt load 0: total 5

    result = RiskAssessment.call(business: business)

    assert_equal 5, result[:breakdown].values.sum
    assert_equal "Very High Risk", result[:risk_category]
  end

  # Result shape and details

  test "result has the category, the four scores and the portfolio details" do
    business = create_business(years_in_operation: 7, annual_revenue: 200_000)
    fund(business, 10_000, paid: 10_000)
    fund(business, 20_000, paid: 5_000)
    add_application(business, status: "pending", amount: 99_000)

    result = RiskAssessment.call(business: business)

    assert_equal %i[risk_category breakdown details], result.keys
    assert_equal(
      %i[years_in_operation_score annual_revenue_score payment_history_score debt_load_score],
      result[:breakdown].keys
    )
    assert_equal(
      {
        years_in_operation: 7,
        annual_revenue: 200_000,
        funded_applications: 2,
        paid_off_applications: 1,
        total_remaining_balance: 15_000
      },
      result[:details]
    )
  end

  # Query efficiency

  test "query count does not grow with the number of funded applications" do
    small_portfolio = create_business
    fund(small_portfolio, 10_000, paid: 1_000)

    large_portfolio = create_business
    5.times { fund(large_portfolio, 10_000, paid: 1_000) }

    assert_equal(
      count_queries { RiskAssessment.call(business: small_portfolio) },
      count_queries { RiskAssessment.call(business: large_portfolio) }
    )
  end

  test "RiskAssessment cannot be instantiated directly" do
    assert_raises(NoMethodError) { RiskAssessment.new(business: Business.new) }
  end

  private

  def breakdown(business)
    RiskAssessment.call(business: business)[:breakdown]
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
      add_payment(application, paid) unless paid.zero?
    end
  end

  def add_payment(application, amount)
    application.payments.create!(
      amount: amount,
      payment_date: 1.week.ago.to_date,
      payment_method: "ach",
      reference_number: "REF-#{SecureRandom.hex(6)}"
    )
  end

  # Counts queries that reach the database (the query cache is bypassed so
  # repeated identical queries are counted too).
  def count_queries
    count = 0
    counter = ->(*, payload) { count += 1 unless payload[:name] == "SCHEMA" }
    ActiveRecord::Base.uncached do
      ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { yield }
    end
    count
  end
end
