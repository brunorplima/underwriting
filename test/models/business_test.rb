# == Schema Information
#
# Table name: businesses
#
#  id                 :integer          not null, primary key
#  annual_revenue     :decimal(, )
#  email              :string
#  industry           :string
#  name               :string
#  years_in_operation :integer
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#
require "test_helper"

class BusinessTest < ActiveSupport::TestCase
  setup do
    @business = Business.create!(
      name: "Test Business",
      email: "owner@example.com",
      annual_revenue: 150_000,
      years_in_operation: 5,
      industry: "Logistics"
    )
  end

  # A business with no applications

  test "portfolio figures are all zero when the business has no applications" do
    assert_equal 0, @business.total_funded_amount
    assert_equal 0, @business.total_payments_amount
    assert_equal 0, @business.total_remaining_balance
    assert_equal 0, @business.funded_applications_count
    assert_equal 0, @business.paid_off_applications_count
  end

  # total_funded_amount and funded_applications_count

  test "funded figures only include funded applications" do
    fund(10_000)
    fund(25_000)
    add_application(status: "pending", amount: 50_000)
    add_application(status: "under_review", amount: 60_000)
    add_application(status: "approved", amount: 70_000)
    add_application(status: "declined", amount: 80_000)

    assert_equal 35_000, @business.total_funded_amount
    assert_equal 2, @business.funded_applications_count
  end

  test "funded figures ignore other businesses' applications" do
    other_business = @business.dup.tap(&:save!)
    other_business.funding_applications.create!(
      requested_amount: 99_000, status: "funded", purpose: "Other", submitted_at: 1.month.ago
    )
    fund(10_000)

    assert_equal 10_000, @business.total_funded_amount
    assert_equal 1, @business.funded_applications_count
  end

  # total_payments_amount

  test "total payments amount adds every payment across applications" do
    fund(10_000, payments: [2_500, 2_500])
    fund(20_000, payments: [5_000])

    assert_equal 10_000, @business.total_payments_amount
  end

  # total_remaining_balance

  test "remaining balance is the funded amount minus payments made" do
    fund(10_000, payments: [10_000])
    fund(20_000, payments: [5_000])
    fund(5_000)

    assert_equal 20_000, @business.total_remaining_balance
  end

  test "remaining balance ignores amounts of applications that are not funded" do
    fund(20_000, payments: [5_000])
    add_application(status: "pending", amount: 50_000)
    add_application(status: "approved", amount: 70_000)

    assert_equal 15_000, @business.total_remaining_balance
  end

  test "remaining balance is zero when every funded application is paid off" do
    fund(10_000, payments: [4_000, 6_000])
    fund(5_000, payments: [5_000])

    assert_equal 0, @business.total_remaining_balance
  end

  # paid_off_applications_count

  test "paid off count only counts funded applications that are fully paid" do
    fund(10_000, payments: [10_000])        # paid off
    fund(8_000, payments: [3_000, 5_000])   # paid off in two payments
    fund(20_000, payments: [5_000])         # partially paid
    fund(5_000)                             # no payments yet
    add_application(status: "pending", amount: 50_000)
    add_application(status: "approved", amount: 70_000)

    assert_equal 2, @business.paid_off_applications_count
  end

  test "paid off count is zero when funded applications have no payments" do
    fund(10_000)
    fund(20_000)

    assert_equal 0, @business.paid_off_applications_count
  end

  private

  def add_application(status:, amount:)
    @business.funding_applications.create!(
      requested_amount: amount,
      status: status,
      purpose: "Working capital",
      submitted_at: 1.month.ago
    )
  end

  def fund(amount, payments: [])
    add_application(status: "funded", amount: amount).tap do |application|
      payments.each do |payment_amount|
        application.payments.create!(
          amount: payment_amount,
          payment_date: 1.week.ago.to_date,
          payment_method: "ach",
          reference_number: "REF-#{SecureRandom.hex(6)}"
        )
      end
    end
  end
end
