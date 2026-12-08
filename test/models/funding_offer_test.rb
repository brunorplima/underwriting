# == Schema Information
#
# Table name: funding_offers
#
#  id                     :integer          not null, primary key
#  expires_at             :datetime
#  factor_rate            :decimal(, )
#  offered_amount         :decimal(, )
#  status                 :string
#  term_weeks             :integer
#  total_payback          :decimal(, )
#  weekly_payment         :decimal(, )
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  funding_application_id :integer          not null
#
# Indexes
#
#  index_funding_offers_on_funding_application_id  (funding_application_id)
#
# Foreign Keys
#
#  funding_application_id  (funding_application_id => funding_applications.id)
#
require "test_helper"

class FundingOfferTest < ActiveSupport::TestCase
  # payment_schedule (no database writes: it only reads the offer's own attributes)

  setup do
    @offer = FundingOffer.new(total_payback: 24_000, weekly_payment: 2_000, term_weeks: 12)
  end

  test "payment schedule has one payment per week of the term, numbered from 1" do
    schedule = @offer.payment_schedule

    assert_equal (1..12).to_a, schedule.map { |payment| payment[:week] }
  end

  test "payment schedule: each payment has the week, date, amount and remaining balance" do
    assert_equal(
      %i[week payment_date payment_amount remaining_balance],
      @offer.payment_schedule.first.keys
    )
  end

  test "payment schedule: first payment is due today and the rest follow weekly" do
    travel_to Time.zone.local(2026, 1, 5, 12) do
      dates = @offer.payment_schedule.map { |payment| payment[:payment_date] }

      assert_equal Date.new(2026, 1, 5), dates.first
      assert_equal Date.new(2026, 1, 12), dates.second
      assert_equal Date.new(2026, 3, 23), dates.last
      assert(dates.each_cons(2).all? { |earlier, later| later - earlier == 7 })
    end
  end

  test "payment schedule: first payment is due today in the app's time zone, whatever the server's clock zone" do
    # 00:30 on 5 January in the app's time zone is still 4 January on a server
    # whose clock runs behind it (e.g. a machine set to US Central time).
    travel_to Time.zone.local(2026, 1, 5, 0, 30) do
      assert_equal Date.new(2026, 1, 5), @offer.payment_schedule.first[:payment_date]
    end
  end

  test "payment schedule: every payment is the weekly payment" do
    amounts = @offer.payment_schedule.map { |payment| payment[:payment_amount] }

    assert_equal [2_000] * 12, amounts
  end

  test "payment schedule: remaining balance is what is left after that week's payment" do
    balances = @offer.payment_schedule.map { |payment| payment[:remaining_balance] }

    assert_equal [22_000, 20_000, 18_000], balances.first(3)
    assert_equal 0, balances.last
  end

  test "payment schedule length follows the term" do
    @offer.term_weeks = 26

    assert_equal 26, @offer.payment_schedule.size
  end
end
