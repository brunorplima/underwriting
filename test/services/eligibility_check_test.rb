require "test_helper"

class EligibilityCheckTest < ActiveSupport::TestCase
  OPERATION_FAIL = "Business must be in operation for at least 1 year".freeze
  REVENUE_FAIL = "Annual revenue must be at least $50,000".freeze
  APPLICATIONS_FAIL = "Business must not have more than 2 applications in ongoing process".freeze

  # The rule list

  test "rules are checked in a fixed order" do
    assert_equal(
      %i[years_in_operation minimum_revenue existing_open_applications],
      EligibilityCheck::RULES.map(&:key)
    )
  end

  test "each rule carries its failure message" do
    assert_equal OPERATION_FAIL, rule(:years_in_operation).message
    assert_equal REVENUE_FAIL, rule(:minimum_revenue).message
    assert_equal APPLICATIONS_FAIL, rule(:existing_open_applications).message
  end

  # Years in operation rule (no database needed)

  test "years in operation rule fails for a business with 0 years" do
    refute rule(:years_in_operation).passes?(Business.new(years_in_operation: 0))
  end

  test "years in operation rule passes from 1 year" do
    assert rule(:years_in_operation).passes?(Business.new(years_in_operation: 1))
    assert rule(:years_in_operation).passes?(Business.new(years_in_operation: 20))
  end

  # Minimum revenue rule (no database needed)

  test "minimum revenue rule fails below 50,000" do
    refute rule(:minimum_revenue).passes?(Business.new(annual_revenue: 49_999))
    refute rule(:minimum_revenue).passes?(Business.new(annual_revenue: 49_999.99))
  end

  test "minimum revenue rule passes from 50,000" do
    assert rule(:minimum_revenue).passes?(Business.new(annual_revenue: 50_000))
    assert rule(:minimum_revenue).passes?(Business.new(annual_revenue: 1_000_000))
  end

  # Open applications rule

  test "open applications rule passes with no applications" do
    assert rule(:existing_open_applications).passes?(create_business)
  end

  test "open applications rule passes with 2 pending or under review applications" do
    business = create_business
    add_application(business, "pending")
    add_application(business, "under_review")

    assert rule(:existing_open_applications).passes?(business)
  end

  test "open applications rule fails with 3 pending or under review applications" do
    business = create_business
    add_application(business, "pending")
    add_application(business, "under_review")
    add_application(business, "under_review")

    refute rule(:existing_open_applications).passes?(business)
  end

  test "open applications rule ignores approved, declined and funded applications" do
    business = create_business
    add_application(business, "pending")
    add_application(business, "pending")
    add_application(business, "approved")
    add_application(business, "declined")
    add_application(business, "funded")

    assert rule(:existing_open_applications).passes?(business)
  end

  test "open applications rule ignores other businesses' applications" do
    business = create_business
    other_business = create_business
    3.times { add_application(other_business, "pending") }

    assert rule(:existing_open_applications).passes?(business)
  end

  # EligibilityCheck.call

  test "an eligible business gets no reasons" do
    result = EligibilityCheck.call(business: create_business)

    assert_equal({ is_eligible: true, reasons: [] }, result)
  end

  test "a business failing one rule gets only that rule's message" do
    result = EligibilityCheck.call(business: create_business(annual_revenue: 10_000))

    assert_equal({ is_eligible: false, reasons: [REVENUE_FAIL] }, result)
  end

  test "a business failing every rule gets every message in rule order" do
    business = create_business(years_in_operation: 0, annual_revenue: 10_000)
    3.times { add_application(business, "pending") }

    result = EligibilityCheck.call(business: business)

    assert_equal false, result[:is_eligible]
    assert_equal [OPERATION_FAIL, REVENUE_FAIL, APPLICATIONS_FAIL], result[:reasons]
  end

  test "call evaluates each rule only once" do
    business = create_business
    queries = count_queries(/funding_applications/) { EligibilityCheck.call(business: business) }

    assert_equal 1, queries
  end

  test "EligibilityCheck cannot be instantiated directly" do
    assert_raises(NoMethodError) { EligibilityCheck.new(business: create_business) }
  end

  private

  def rule(key)
    EligibilityCheck::RULES.find { |rule| rule.key == key }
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

  def add_application(business, status)
    business.funding_applications.create!(
      requested_amount: 10_000,
      status: status,
      purpose: "Working capital",
      submitted_at: 1.month.ago
    )
  end

  def count_queries(pattern)
    count = 0
    counter = ->(*, payload) { count += 1 if payload[:sql].match?(pattern) }
    ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { yield }
    count
  end
end
