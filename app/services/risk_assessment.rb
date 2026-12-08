class RiskAssessment < ApplicationService
  LOW_RISK_CATEGORY = 'Low Risk'.freeze
  MEDIUM_RISK_CATEGORY = 'Medium Risk'.freeze
  HIGH_RISK_CATEGORY = 'High Risk'.freeze
  VERY_HIGH_RISK_CATEGORY = 'Very High Risk'.freeze

  YEARS_IN_OPERATION_RISK_SCORES = {
    10.. => 25,
    5..9 => 20,
    3..4 => 10,
    1..2 => 5,
    ..0 => 0,
  }.freeze

  ANNUAL_REVENUE_RISK_SCORES = {
    500_000.. => 25,
    250_000...500_000 => 20,
    100_000...250_000 => 15,
    50_000...100_000 => 10,
    0...50_000 => 5,
    ...0 => 0,
  }.freeze

  # A debt ratio (remaining balance / annual revenue) below 1% counts as no debt.
  NO_DEBT_RATIO_LIMIT = 0.01
  NO_DEBT_SCORE = 20

  # Upper limit of each debt band, inclusive (a ratio of exactly 0.2 scores 15).
  # A ratio is scored by the lowest limit it does not exceed.
  DEBT_LOAD_RISK_SCORES = {
    0.2 => 15,
    0.4 => 10,
    0.6 => 5,
    Float::INFINITY => 0,
  }.freeze

  RISK_CATEGORIES = {
    80.. => LOW_RISK_CATEGORY,
    60...80 => MEDIUM_RISK_CATEGORY,
    40...60 => HIGH_RISK_CATEGORY,
    ...40 => VERY_HIGH_RISK_CATEGORY,
  }.freeze

  def call
    {
      risk_category: risk_category,
      breakdown: risk_breakdown,
      details: business_risk_details
    }
  end

  private

  attr_reader :business

  def risk_breakdown
    {
      years_in_operation_score:,
      annual_revenue_score:,
      payment_history_score:,
      debt_load_score:
    }
  end

  def business_risk_details
    {
      years_in_operation: business.years_in_operation,
      annual_revenue: business.annual_revenue,
      funded_applications: funded_applications_count,
      paid_off_applications: paid_off_applications_count,
      total_remaining_balance: business.total_remaining_balance
    }
  end

  def risk_category
    @risk_category_string ||= RISK_CATEGORIES.find do |range, category|
      range.include?(risk_score)
    end
    @risk_category_string[1]
  end

  def risk_score
    @risk_score ||= years_in_operation_score + annual_revenue_score + payment_history_score + debt_load_score
  end

  def years_in_operation_score
    @years_in_operation_score ||= YEARS_IN_OPERATION_RISK_SCORES.find do |range, score|
      range.include?(business.years_in_operation)
    end.last
  end

  def annual_revenue_score
    @annual_revenue_score ||= ANNUAL_REVENUE_RISK_SCORES.find do |range, score|
      range.include?(business.annual_revenue)
    end.last
  end

  def payment_history_score
    if funded_applications_count == 0
      @payment_history_score ||= 15
    else
      paid_off_apps_count = paid_off_applications_count
      @payment_history_score ||= (paid_off_apps_count.to_f / funded_applications_count) * 30
    end
  end

  def debt_load_score
    @debt_load_score ||= begin
      ratio = total_balance / business.annual_revenue

      if ratio < NO_DEBT_RATIO_LIMIT
        NO_DEBT_SCORE
      else
        DEBT_LOAD_RISK_SCORES.sort.find { |upper_limit, _score| ratio <= upper_limit }.last
      end
    end
  end

  def paid_off_applications_count
    @paid_off_applications_count ||= business.paid_off_applications_count
  end

  def funded_applications_count
    @funded_applications_count ||= business.funded_applications_count
  end

  def total_balance
    @total_balance ||= business.total_funded_amount - business.payments.on_funded_applications.sum(:amount)
  end
end
