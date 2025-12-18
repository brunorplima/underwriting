class CreateFundingApplications < ActiveRecord::Migration[7.1]
  def change
    create_table :funding_applications do |t|
      t.references :business, null: false, foreign_key: true
      t.decimal :requested_amount
      t.string :status
      t.string :purpose
      t.datetime :submitted_at

      t.timestamps
    end
  end
end
