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
  # test "the truth" do
  #   assert true
  # end
end
