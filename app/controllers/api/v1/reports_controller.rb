module Api
  module V1
    class ReportsController < ApplicationController
      def overdue
        threshold_date = 30.day.ago.beginning_of_day

        overdue_applications = FundingApplication.funded
          .joins(:payments)
          .merge(FundingApplication.not_paid_off)
          .group('funding_applications.id')
          .having('MAX(payments.payment_date) < ?', threshold_date)
          .select('funding_applications.*', 'MAX(payments.payment_date) as last_payment_date')
          .distinct

        render json: overdue_applications
      end
    end
  end
end
