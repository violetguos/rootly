module ApplicationHelper
  SLACK_USER_ID_PATTERN = /\A[UW][A-Z0-9]{8,11}\z/

  def slack_user_id?(value)
    value.present? && value.match?(SLACK_USER_ID_PATTERN)
  end

  def slack_channel_url(channel_id)
    return unless channel_id.present?
    team_id = slack_team_id
    return unless team_id.present?
    "https://app.slack.com/client/#{team_id}/#{channel_id}"
  end

  def slack_user_url(user_id)
    return unless user_id.present?
    team_id = slack_team_id
    return unless team_id.present?
    "https://app.slack.com/client/#{team_id}/#{user_id}"
  end

  def slack_user_display_name(user_id)
    return user_id unless slack_user_id?(user_id)
    return user_id if Rails.env.test?

    Rails.cache.fetch("slack/user/#{user_id}", expires_in: 1.hour) do
      client = Slack::Web::Client.new(token: ENV.fetch("SLACK_BOT_TOKEN"))
      profile = client.users_info(user: user_id).user.profile
      profile.display_name.presence || profile.real_name.presence || user_id
    end
  rescue => e
    Rails.logger.warn("Failed to fetch Slack user #{user_id}: #{e.message}")
    user_id
  end

  def sort_dropdown_options
    [
      [ "Title (A\u2013Z)", "title_asc" ],
      [ "Title (Z\u2013A)", "title_desc" ],
      [ "Severity (sev0 first)", "severity_asc" ],
      [ "Severity (sev2 first)", "severity_desc" ],
      [ "Newest first", "created_at_desc" ],
      [ "Oldest first", "created_at_asc" ]
    ]
  end

  private

  def slack_team_id
    return ENV["SLACK_TEAM_ID"] if ENV["SLACK_TEAM_ID"].present?
    return nil if Rails.env.test?

    Rails.cache.fetch("slack/team_id", expires_in: 1.day) do
      client = Slack::Web::Client.new(token: ENV.fetch("SLACK_BOT_TOKEN"))
      client.auth_test["team_id"]
    end
  rescue => e
    Rails.logger.warn("Failed to fetch Slack team ID: #{e.message}")
    nil
  end
end
