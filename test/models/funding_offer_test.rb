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
  # test "the truth" do
  #   assert true
  # end
end
