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
class FundingApplicationSerializer < ActiveModel::Serializer
  attributes :id,
    :purpose,
    :requested_amount,
    :status,
    :submitted_at,
    :created_at,
    :updated_at,
    :business_id,
    :payment_status
end
