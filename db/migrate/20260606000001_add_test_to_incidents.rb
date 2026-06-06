class AddTestToIncidents < ActiveRecord::Migration[8.1]
  def change
    add_column :incidents, :test, :boolean, default: false, null: false
  end
end
