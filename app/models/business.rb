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
class Business < ApplicationRecord

  has_many :funding_applications
  has_many :payments, through: :funding_applications

  validates :name, presence: true
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :annual_revenue, presence: true, numericality: { greater_than: 0 }
  validates :years_in_operation, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :industry, presence: true

  def total_remaining_balance
    total_funded_amount - total_payments_amount
  end

  def paid_off_applications_count
    funding_applications.paid_off.to_a.count
  end

  def funded_applications_count
    funding_applications.funded.count
  end

  def total_funded_amount
    funding_applications.funded.sum(:requested_amount)
  end

  def total_payments_amount
    payments.sum(:amount)
  end
end
