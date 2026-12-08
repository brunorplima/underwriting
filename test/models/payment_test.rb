# == Schema Information
#
# Table name: payments
#
#  id                     :integer          not null, primary key
#  amount                 :decimal(, )
#  payment_date           :date
#  payment_method         :string
#  reference_number       :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  funding_application_id :integer          not null
#
# Indexes
#
#  index_payments_on_funding_application_id  (funding_application_id)
#
# Foreign Keys
#
#  funding_application_id  (funding_application_id => funding_applications.id)
#
require "test_helper"

class PaymentTest < ActiveSupport::TestCase
  setup do
    @business = create_business
    @funded = add_application(@business, "funded")
    @other_funded = add_application(@business, "funded")
    @declined = add_application(@business, "declined")
    @pending = add_application(@business, "pending")
  end

  # on_funded_applications

  test "on_funded_applications only includes payments on funded applications" do
    on_funded = add_payment(@funded, 1_000)
    on_other_funded = add_payment(@other_funded, 2_000)
    add_payment(@declined, 4_000)
    add_payment(@pending, 8_000)

    assert_equal [on_funded, on_other_funded].sort_by(&:id), Payment.on_funded_applications.order(:id).to_a
  end

  test "on_funded_applications returns a relation that can be chained" do
    add_payment(@funded, 1_000, method: "ach")
    add_payment(@funded, 2_000, method: "wire")
    add_payment(@declined, 4_000, method: "ach")

    relation = Payment.on_funded_applications

    assert_kind_of ActiveRecord::Relation, relation
    assert_equal 1_000, relation.where(payment_method: "ach").sum(:amount)
    assert_equal 3_000, relation.sum(:amount)
  end

  test "on_funded_applications through a business only includes that business's payments" do
    add_payment(@funded, 1_000)
    add_payment(@declined, 4_000)
    other_business = create_business
    add_payment(add_application(other_business, "funded"), 16_000)

    assert_equal 1_000, @business.payments.on_funded_applications.sum(:amount)
    assert_equal 17_000, Payment.on_funded_applications.sum(:amount)
  end

  test "on_funded_applications is empty when no funded application has payments" do
    add_payment(@declined, 4_000)

    assert_empty Payment.on_funded_applications
    assert_equal 0, @business.payments.on_funded_applications.sum(:amount)
  end

  private

  def create_business
    Business.create!(
      name: "Test Business",
      email: "owner@example.com",
      annual_revenue: 150_000,
      years_in_operation: 5,
      industry: "Logistics"
    )
  end

  def add_application(business, status)
    business.funding_applications.create!(
      requested_amount: 50_000,
      status: status,
      purpose: "Working capital",
      submitted_at: 1.month.ago
    )
  end

  def add_payment(application, amount, method: "ach")
    application.payments.create!(
      amount: amount,
      payment_date: 1.week.ago.to_date,
      payment_method: method,
      reference_number: "REF-#{SecureRandom.hex(6)}"
    )
  end
end
