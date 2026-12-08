require "test_helper"

# Characterization tests for the overdue report.
#
# An application is overdue when it is funded, not yet paid off, and its most recent
# payment is more than 30 days old. Tests marked "Current behaviour" pin down results
# that look like bugs, so a change to them is a deliberate decision.
class Api::V1::ReportsControllerTest < ActionDispatch::IntegrationTest
  TODAY = Time.zone.local(2026, 6, 15, 12)

  setup do
    @business = Business.create!(
      name: "Test Business",
      email: "owner@example.com",
      annual_revenue: 150_000,
      years_in_operation: 5,
      industry: "Logistics"
    )
  end

  test "lists funded applications whose last payment is more than 30 days old" do
    overdue = funded(payments: { 1_000 => Date.new(2026, 5, 1) })

    assert_equal [overdue.id], overdue_ids
  end

  test "leaves out applications paid within the last 30 days" do
    funded(payments: { 1_000 => Date.new(2026, 6, 10) })
    funded(payments: { 1_000 => Date.new(2026, 5, 17) }) # 29 days ago

    assert_empty overdue_ids
  end

  test "goes by the most recent payment, not the oldest" do
    funded(payments: { 1_000 => Date.new(2026, 1, 1), 2_000 => Date.new(2026, 6, 10) })
    overdue = funded(payments: { 1_000 => Date.new(2026, 1, 1), 2_000 => Date.new(2026, 2, 1) })

    assert_equal [overdue.id], overdue_ids
  end

  # Current behaviour: SQLite compares the date '2026-05-16' with the timestamp
  # '2026-05-16 00:00:00' as text, so a payment exactly 30 days old already counts.
  test "a last payment exactly 30 days old counts as overdue" do
    overdue = funded(payments: { 1_000 => Date.new(2026, 5, 16) })

    assert_equal [overdue.id], overdue_ids
  end

  test "leaves out paid off applications" do
    funded(payments: { 10_000 => Date.new(2026, 1, 1) })

    assert_empty overdue_ids
  end

  test "leaves out applications that are not funded" do
    application = create_application(status: "declined")
    add_payment(application, 1_000, Date.new(2026, 1, 1))

    assert_empty overdue_ids
  end

  # Current behaviour, possibly a bug: the report joins payments, so a funded
  # application that has never received a payment is never reported as overdue.
  test "leaves out funded applications with no payments at all" do
    funded(payments: {})

    assert_empty overdue_ids
  end

  test "lists each overdue application once, however many payments it has" do
    overdue = funded(payments: { 1_000 => Date.new(2026, 1, 1), 2_000 => Date.new(2026, 2, 1), 500 => Date.new(2026, 3, 1) })

    assert_equal [overdue.id], overdue_ids
  end

  # Current behaviour: the query selects last_payment_date, but the serializer drops it.
  test "returns the serialized applications, without the last payment date" do
    overdue = funded(payments: { 1_000 => Date.new(2026, 5, 1) })

    application = report.find { |entry| entry["id"] == overdue.id }

    assert_equal(
      %w[id purpose requested_amount status submitted_at created_at updated_at business_id payment_status],
      application.keys
    )
    assert_equal "in_progress", application["payment_status"]
  end

  private

  # Only this test's applications, so fixture rows cannot affect the result.
  def overdue_ids
    report.map { |entry| entry["id"] } & @business.funding_applications.ids
  end

  def report
    travel_to(TODAY) { get "/api/v1/reports/overdue" }
    assert_response :ok
    JSON.parse(response.body)
  end

  def funded(payments:)
    create_application(status: "funded").tap do |application|
      payments.each { |amount, date| add_payment(application, amount, date) }
    end
  end

  def create_application(status:)
    @business.funding_applications.create!(
      requested_amount: 10_000, status: status, purpose: "Working capital", submitted_at: TODAY - 6.months
    )
  end

  def add_payment(application, amount, date)
    application.payments.create!(
      amount: amount, payment_date: date, payment_method: "ach", reference_number: "REF-#{SecureRandom.hex(6)}"
    )
  end
end
