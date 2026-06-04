class CreateIncidents < ActiveRecord::Migration[8.1]
  def change
    create_table :incidents do |t|
      t.string :title, null: false
      t.text :description
      t.string :severity
      t.string :creator, null: false
      t.string :status, null: false, default: "declared"
      t.datetime :resolved_at

      t.timestamps
    end
  end
end
