class EligibilityCheck < ApplicationService
  OPERATION_FAIL_MESSAGE = 'Business must be in operation for at least 1 year'.freeze
  REVENUE_FAIL_MESSAGE = 'Annual revenue must be at least $50,000'.freeze
  APPLICATIONS_FAIL_MESSAGE = 'Business must not have more than 2 applications in ongoing process'.freeze

  Rule = Data.define(:key, :message, :check) do
    def passes?(business) = check.call(business)
  end

  RULES = [
    Rule.new(
      key: :years_in_operation,
      message: OPERATION_FAIL_MESSAGE,
      check: ->(business) { business.years_in_operation >= 1 }
    ),
    Rule.new(
      key: :minimum_revenue,
      message: REVENUE_FAIL_MESSAGE,
      check: ->(business) { business.annual_revenue >= 50_000 }
    ),
    Rule.new(
      key: :existing_open_applications,
      message: APPLICATIONS_FAIL_MESSAGE,
      check: ->(business) {
        business.funding_applications.where(status: [FundingApplication::PENDING_STATUS, FundingApplication::UNDER_REVIEW_STATUS]).count <= 2
      }
    ),
  ].freeze

  def call
    reasons = eligibility_reasons
    {
      is_eligible: reasons.empty?,
      reasons:
    }
  end

  private

  attr_reader :business

  def eligibility_reasons
    RULES.reject {|rule| rule.passes?(business) }.map(&:message)
  end
end
