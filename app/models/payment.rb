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
class Payment < ApplicationRecord
  belongs_to :funding_application

  PAYMENT_METHODS = %w[ach wire check].freeze

  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :payment_date, presence: true
  validates :payment_method, presence: true, inclusion: { in: PAYMENT_METHODS }
  validates :reference_number, presence: true, uniqueness: true

  scope :on_funded_applications, -> do
    where(funding_application: FundingApplication.funded)
  end

  def is_overdue?
    payment_date < 30.day.ago.beginning_of_day
  end
end
