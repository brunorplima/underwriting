# == Schema Information
#
# Table name: funding_applications
#
#  id               :integer          not null, primary key
#  purpose          :string
#  requested_amount :decimal(, )
#  status           :string
#  submitted_at     :datetime
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  business_id      :integer          not null
#
# Indexes
#
#  index_funding_applications_on_business_id  (business_id)
#
# Foreign Keys
#
#  business_id  (business_id => businesses.id)
#
require "test_helper"

class FundingApplicationTest < ActiveSupport::TestCase
  setup do
    @business = Business.create!(
      name: "Test Business",
      email: "owner@example.com",
      annual_revenue: 150_000,
      years_in_operation: 5,
      industry: "Logistics"
    )
  end

  # Validations

  test "is valid with an amount, a known status and a purpose" do
    assert build_application.valid?
  end

  test "requires a requested amount greater than 0" do
    assert_not build_application(requested_amount: nil).valid?
    assert_not build_application(requested_amount: 0).valid?
    assert build_application(requested_amount: 0.01).valid?
  end

  test "requires one of the known statuses" do
    %w[pending under_review approved declined funded].each do |status|
      assert build_application(status: status).valid?, "#{status} should be valid"
    end
    assert_not build_application(status: "paid").valid?
    assert_not build_application(status: nil).valid?
  end

  test "requires a purpose" do
    assert_not build_application(purpose: nil).valid?
  end

  # balance

  test "balance is the requested amount minus everything paid" do
    application = create_application(status: "funded", requested_amount: 10_000)
    add_payment(application, 1_500)
    add_payment(application, 2_500)

    assert_equal 6_000, application.balance
  end

  test "balance is the full requested amount when nothing has been paid" do
    assert_equal 10_000, create_application(status: "funded", requested_amount: 10_000).balance
  end

  test "balance is nil for an application that is not funded" do
    application = create_application(status: "approved", requested_amount: 10_000)
    add_payment(application, 1_000)

    assert_nil application.balance
  end

  # payment_status and its predicates

  test "payment status is paid_off when the balance is 0" do
    application = create_application(status: "funded", requested_amount: 10_000)
    add_payment(application, 10_000)

    assert_equal "paid_off", application.payment_status
    assert application.paid_off?
    assert_not application.in_progress?
    assert_not application.is_nothing_paid?
  end

  test "payment status is in_progress when part of the amount has been paid" do
    application = create_application(status: "funded", requested_amount: 10_000)
    add_payment(application, 0.01)

    assert_equal "in_progress", application.payment_status
    assert application.in_progress?
    assert_not application.paid_off?
    assert_not application.is_nothing_paid?
  end

  test "payment status is no_payments when nothing has been paid" do
    application = create_application(status: "funded", requested_amount: 10_000)

    assert_equal "no_payments", application.payment_status
    assert application.is_nothing_paid?
    assert_not application.paid_off?
    assert_not application.in_progress?
  end

  # Current behaviour, possibly a bug: a negative balance falls through to no_payments.
  test "payment status of an overpaid application is no_payments" do
    application = create_application(status: "funded", requested_amount: 10_000)
    add_payment(application, 10_001)

    assert_equal(-1, application.balance)
    assert_equal "no_payments", application.payment_status
  end

  test "payment status is nil for an application that is not funded" do
    %w[pending under_review approved declined].each do |status|
      application = create_application(status: status)

      assert_nil application.payment_status, "#{status} should have no payment status"
      assert_not application.paid_off?
      assert_not application.in_progress?
      assert_not application.is_nothing_paid?
    end
  end

  # Status predicates

  test "approved? and funded? follow the status" do
    assert create_application(status: "approved").approved?
    assert_not create_application(status: "funded").approved?
    assert create_application(status: "funded").funded?
    assert_not create_application(status: "approved").funded?
  end

  # Status scopes

  test "status scopes only include applications with that status" do
    applications = %w[pending approved declined funded under_review].index_with do |status|
      create_application(status: status)
    end
    mine = FundingApplication.where(business: @business)

    assert_equal [applications["pending"]], mine.pending.to_a
    assert_equal [applications["approved"]], mine.approved.to_a
    assert_equal [applications["declined"]], mine.declined.to_a
    assert_equal [applications["funded"]], mine.funded.to_a
    assert_equal [applications["under_review"]], mine.with_status("under_review").to_a
  end

  # paid_off scope

  test "paid_off includes funded applications whose payments add up to the requested amount" do
    paid_off = create_application(status: "funded", requested_amount: 10_000)
    add_payment(paid_off, 4_000)
    add_payment(paid_off, 6_000)
    partly_paid = create_application(status: "funded", requested_amount: 10_000)
    add_payment(partly_paid, 4_000)
    create_application(status: "funded", requested_amount: 10_000) # nothing paid

    assert_equal [paid_off.id], scoped_ids(:paid_off)
  end

  test "paid_off leaves out applications that are not funded, even when fully paid" do
    application = create_application(status: "approved", requested_amount: 10_000)
    add_payment(application, 10_000)

    assert_empty scoped_ids(:paid_off)
  end

  test "paid_off leaves out overpaid applications" do
    application = create_application(status: "funded", requested_amount: 10_000)
    add_payment(application, 10_001)

    assert_empty scoped_ids(:paid_off)
  end

  # not_paid_off scope

  test "not_paid_off includes applications whose payments add up to less than the requested amount" do
    partly_paid = create_application(status: "funded", requested_amount: 10_000)
    add_payment(partly_paid, 4_000)
    paid_off = create_application(status: "funded", requested_amount: 10_000)
    add_payment(paid_off, 10_000)

    assert_equal [partly_paid.id], scoped_ids(:not_paid_off)
  end

  # Current behaviour: the scope joins payments, so it only sees applications that have some.
  test "not_paid_off leaves out applications with no payments at all" do
    create_application(status: "funded", requested_amount: 10_000)

    assert_empty scoped_ids(:not_paid_off)
  end

  # Current behaviour: unlike paid_off, it does not check the status.
  test "not_paid_off includes partly paid applications of any status" do
    approved = create_application(status: "approved", requested_amount: 10_000)
    add_payment(approved, 1_000)

    assert_equal [approved.id], scoped_ids(:not_paid_off)
  end

  private

  def build_application(**attributes)
    @business.funding_applications.build(
      { requested_amount: 10_000, status: "pending", purpose: "Working capital", submitted_at: 1.week.ago }
        .merge(attributes)
    )
  end

  def create_application(**attributes)
    build_application(**attributes).tap(&:save!)
  end

  def add_payment(application, amount)
    application.payments.create!(
      amount: amount,
      payment_date: 1.week.ago.to_date,
      payment_method: "ach",
      reference_number: "REF-#{SecureRandom.hex(6)}"
    )
  end

  def scoped_ids(scope)
    FundingApplication.where(business: @business).public_send(scope).map(&:id).sort
  end
end
