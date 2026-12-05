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
class FundingApplication < ApplicationRecord
  belongs_to :business
  has_many :payments
  has_many :funding_offers
  has_many :status_transitions

  FUNDED_STATUS = 'funded'.freeze
  DECLINED_STATUS = 'declined'.freeze
  APPROVED_STATUS = 'approved'.freeze
  UNDER_REVIEW_STATUS = 'under_review'.freeze
  PENDING_STATUS = 'pending'.freeze

  STATUSES = [PENDING_STATUS, UNDER_REVIEW_STATUS, APPROVED_STATUS, DECLINED_STATUS, FUNDED_STATUS].freeze

  PAID_OFF_SITUATION = 'paid_off'.freeze
  IN_PROGRESS_SITUATION = 'in_progress'.freeze
  NO_PAYMENTS_SITUATION = 'no_payments'.freeze

  validates :requested_amount, presence: true, numericality: { greater_than: 0 }
  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :purpose, presence: true

  scope :pending, -> { where(status: 'pending') }
  scope :approved, -> { where(status: 'approved') }
  scope :declined, -> { where(status: 'declined') }
  scope :funded, -> { where(status: 'funded') }
  scope :with_status, -> (status) { where(status: status) }
  scope :not_paid_off, -> do
    joins(:payments)
    .group('funding_applications.id')
    .having('SUM(payments.amount) < funding_applications.requested_amount')
  end
  scope :paid_off, -> do
    joins(:payments)
    .where('funding_applications.status = ?', FUNDED_STATUS)
    .group('funding_applications.id')
    .having('SUM(payments.amount) = funding_applications.requested_amount')
  end

  def payment_status
    return nil unless funded?
    return PAID_OFF_SITUATION if balance == 0
    return IN_PROGRESS_SITUATION if balance > 0 && balance < requested_amount
    NO_PAYMENTS_SITUATION
  end

  def balance
    return nil unless funded?

    total_paid = payments.sum(:amount)
    requested_amount - total_paid
  end

  def paid_off?
    payment_status == PAID_OFF_SITUATION
  end

  def in_progress?
    payment_status == IN_PROGRESS_SITUATION
  end

  def is_nothing_paid?
    payment_status == NO_PAYMENTS_SITUATION
  end

  def approved?
    status == APPROVED_STATUS
  end

  def funded?
    status == FUNDED_STATUS
  end
end
