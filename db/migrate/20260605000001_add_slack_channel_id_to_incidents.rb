class AddSlackChannelIdToIncidents < ActiveRecord::Migration[8.1]
  def change
    add_column :incidents, :slack_channel_id, :string
  end
end
