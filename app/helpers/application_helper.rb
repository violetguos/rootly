module ApplicationHelper
  def slack_channel_url(channel_id)
    return unless channel_id.present?
    team_id = slack_team_id
    return unless team_id.present?
    "https://app.slack.com/client/#{team_id}/#{channel_id}"
  end

  def sortable_header(column, label, current_sort, current_dir)
    new_dir = current_sort == column && current_dir == "asc" ? "desc" : "asc"
    arrow = current_sort == column ? (current_dir == "asc" ? " ▲" : " ▼") : ""

    link_to "#{label}#{arrow}",
      incidents_path(sort: column, dir: new_dir),
      data: { turbo_stream: true },
      style: "color: #374151; text-decoration: none; padding: 0.75rem 1rem; display: block; font-weight: 600;"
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
