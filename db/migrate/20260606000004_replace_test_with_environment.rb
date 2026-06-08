class ReplaceTestWithEnvironment < ActiveRecord::Migration[8.1]
  def change
    add_column :incidents, :environment, :string

    up_only do
      Incident.reset_column_information
      Incident.where(test: true).update_all(environment: "test")
      Incident.where(test: false).update_all(environment: "production")
    end

    remove_column :incidents, :test
  end
end
