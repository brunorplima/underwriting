class CreateStatusTransitions < ActiveRecord::Migration[7.1]
  def change
    create_table :status_transitions do |t|
      t.references :funding_application, null: false, foreign_key: true
      t.string :from_status
      t.string :to_status
      t.string :transitioned_by
      t.text :notes
      t.datetime :transitioned_at

      t.timestamps
    end
  end
end
