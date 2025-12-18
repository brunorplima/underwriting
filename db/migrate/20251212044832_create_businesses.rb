class CreateBusinesses < ActiveRecord::Migration[7.1]
  def change
    create_table :businesses do |t|
      t.string :name
      t.string :email
      t.decimal :annual_revenue
      t.integer :years_in_operation
      t.string :industry

      t.timestamps
    end
  end
end
