class BusinessService
  OPERATION_FAIL_MESSAGE = 'Business must be in operation for at least 1 year'.freeze
  REVENUE_FAIL_MESSAGE = 'Annual revenue must be at least $50,000'.freeze
  APPLICATIONS_FAIL_MESSAGE = 'Business must not have more than 2 applications in ongoing process'.freeze

  LOW_RISK_CATEGORY = 'Low Risk'.freeze
  MEDIUM_RISK_CATEGORY = 'Medium Risk'.freeze
  HIGH_RISK_CATEGORY = 'High Risk'.freeze
  VERY_HIGH_RISK_CATEGORY = 'Very High Risk'.freeze

  def initialize(business)
    @business = business

    set_operation_pass
    set_revenue_pass
    set_applications_pass

    set_years_in_operation_risk_score
    set_annual_revenue_risk_score
    set_payment_history_risk_score
    set_debt_load_risk_score
  end

  def eligible?
    @operation_pass && @revenue_pass && @applications_pass
  end

  def eligibility_reasons
    reasons = []

    reasons.push OPERATION_FAIL_MESSAGE unless @operation_pass
    reasons.push REVENUE_FAIL_MESSAGE unless @revenue_pass
    reasons.push APPLICATIONS_FAIL_MESSAGE unless @applications_pass

    reasons
  end

  def total_remaining_balance
    funded_applications = @business.funding_applications.funded
    payments = @business.payments
    total_funded_amount = funded_applications.sum(:requested_amount)
    total_payments_amount = payments.sum(:amount)
    total_funded_amount - total_payments_amount
  end

  def risk_score
    @years_in_operation_score + @annual_revenue_score + @payment_history_score + @debt_load_score
  end

  def risk_breakdown
    {
      years_in_operation_score: @years_in_operation_score,
      annual_revenue_score: @annual_revenue_score,
      payment_history_score: @payment_history_score,
      debt_load_score: @debt_load_score
    }
  end

  def business_risk_details
    {
      years_in_operation: @business.years_in_operation,
      annual_revenue: @business.annual_revenue,
      funded_applications: applications.funded.count,
      paid_off_applications: applications.paid_off.to_a.count,
      total_remaining_balance: total_remaining_balance
    }
  end

  def risk_category
    if risk_score >= 80
      return LOW_RISK_CATEGORY
    elsif risk_score < 80 && risk_score >= 60
      return MEDIUM_RISK_CATEGORY
    elsif risk_score < 60 && risk_score >= 40
      return HIGH_RISK_CATEGORY
    else
      return VERY_HIGH_RISK_CATEGORY
    end
  end

  private

  def set_years_in_operation_risk_score
    if @business.years_in_operation == 0
      @years_in_operation_score = 0
    elsif @business.years_in_operation >= 1 && @business.years_in_operation <= 2
      @years_in_operation_score = 5
    elsif @business.years_in_operation >= 3 && @business.years_in_operation <= 4
      @years_in_operation_score = 10
    elsif @business.years_in_operation >= 5 && @business.years_in_operation <= 9
      @years_in_operation_score = 20
    else
      @years_in_operation_score = 25
    end
  end

  def set_annual_revenue_risk_score
    if @business.annual_revenue < 50_000
      @annual_revenue_score = 5
    elsif @business.annual_revenue >= 50_000 && @business.annual_revenue <= 99_999
      @annual_revenue_score = 10
    elsif @business.annual_revenue >= 100_000 && @business.annual_revenue <= 249_999
      @annual_revenue_score = 15
    elsif @business.annual_revenue >= 250_000 && @business.annual_revenue <= 499_999
      @annual_revenue_score = 20
    else
      @annual_revenue_score = 25
    end
  end

  def set_payment_history_risk_score
    paid_off_apps_count = applications.paid_off.to_a.count
    funded_count = applications.funded.count
    if funded_count == 0
      @payment_history_score = 15
    else
      @payment_history_score = (paid_off_apps_count.to_f / funded_count) * 30
    end
  end

  def set_debt_load_risk_score
    funded = applications.funded
    total_balance = funded.sum(&:balance)
    if total_balance == 0
      @debt_load_score = 20
      return
    end
    
    ratio = total_balance / @business.annual_revenue
    if ratio < 0.01
      @debt_load_score = 20
    elsif ratio >= 0.01 && ratio <= 0.2
      @debt_load_score = 15
    elsif ratio > 0.2 && ratio <= 0.4
      @debt_load_score = 10
    elsif ratio > 0.4 && ratio <= 0.6
      @debt_load_score = 5
    else
      @debt_load_score = 0
    end
  end

  def applications
    @business.funding_applications
  end

  def set_operation_pass
    @operation_pass = @business.years_in_operation >= 1
  end

  def set_revenue_pass
    @revenue_pass = @business.annual_revenue >= 50000
  end

  def set_applications_pass
    @applications_pass = @business.funding_applications.where(status: ['pending', 'under_review']).count <= 2
  end
end