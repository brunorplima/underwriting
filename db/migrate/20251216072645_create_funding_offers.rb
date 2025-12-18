class CreateFundingOffers < ActiveRecord::Migration[7.1]
  def change
    create_table :funding_offers do |t|
      t.references :funding_application, null: false, foreign_key: true
      t.decimal :offered_amount
      t.decimal :factor_rate
      t.integer :term_weeks
      t.decimal :weekly_payment
      t.decimal :total_payback
      t.string :status
      t.datetime :expires_at

      t.timestamps
    end
  end
end
