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
class FundingOffer < ApplicationRecord
  belongs_to :funding_application

  before_validation :set_default_expired_at
  before_validation :set_default_status

  PENDING_STATUS = 'pending'.freeze
  ACCEPTED_STATUS = 'accepted'.freeze
  DECLINED_STATUS = 'declined'.freeze
  EXPIRED_STATUS = 'expired'.freeze

  STATUSES = [PENDING_STATUS, ACCEPTED_STATUS, DECLINED_STATUS, EXPIRED_STATUS].freeze

  validates :offered_amount, numericality: { greater_than: 0 }
  validates :factor_rate, numericality: { minimum: 1.1, maximum: 1.5 }
  validates :term_weeks, numericality: { minimum: 12, maximum: 52 }
  validates :weekly_payment, numericality: { greater_than: 0 }
  validates :total_payback, numericality: { greater_than: 0 }
  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :expires_at, presence: true

  def pending?
    status == PENDING_STATUS
  end

  def accepted?
    status == ACCEPTED_STATUS
  end

  def payment_schedule
    remaining_balance = total_payback
    today = Date.current
    (1..term_weeks).map do |week|
      remaining_balance -= weekly_payment
      {
        week: week,
        payment_date: today + (week - 1) * 7,
        payment_amount: weekly_payment,
        remaining_balance: remaining_balance
      }
    end
  end

  private

  def set_default_expired_at
    self.expires_at ||= 14.days.from_now
  end

  def set_default_status
    self.status ||= PENDING_STATUS
  end
end
