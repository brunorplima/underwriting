# == Schema Information
#
# Table name: status_transitions
#
#  id                     :integer          not null, primary key
#  from_status            :string
#  notes                  :text
#  to_status              :string
#  transitioned_at        :datetime
#  transitioned_by        :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  funding_application_id :integer          not null
#
# Indexes
#
#  index_status_transitions_on_funding_application_id  (funding_application_id)
#
# Foreign Keys
#
#  funding_application_id  (funding_application_id => funding_applications.id)
#
require "test_helper"

class StatusTransitionTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
end
