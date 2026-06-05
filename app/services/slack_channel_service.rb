class SlackChannelService
  def initialize(client: nil, skip_api: nil)
    @client = client || Slack::Web::Client.new(token: ENV.fetch("SLACK_BOT_TOKEN"))
    @skip_api = skip_api.nil? ? Rails.env.test? : skip_api
  end

  def create_incident_channel(title:, severity: nil, description: nil, creator_id:)
    return if @skip_api
    return unless title.present?

    channel_name = sanitize_channel_name(title)
    response = @client.conversations_create(name: channel_name, is_private: false)
    channel_id = response["channel"]["id"]

    invite_creator(channel_id, creator_id)
    post_incident_message(channel_id, title, severity, description)

    channel_id
  rescue Slack::Web::Api::Errors::SlackError => e
    Rails.logger.error("[SlackChannelService] Failed to create channel: #{e.message}")
    nil
  end

  private

  def sanitize_channel_name(title)
    name = title.downcase
    name = name.gsub(/[^a-z0-9 -]/, "")
    name = name.gsub(/\s+/, "-")
    name = name.gsub(/-+/, "-")
    name = name.gsub(/\A-+|-+\z/, "")
    name = "inc-#{name}"
    name[0...80]
  end

  def invite_creator(channel_id, creator_id)
    @client.conversations_invite(channel: channel_id, users: creator_id)
  rescue Slack::Web::Api::Errors::SlackError => e
    Rails.logger.warn("[SlackChannelService] Failed to invite user #{creator_id}: #{e.message}")
  end

  def post_incident_message(channel_id, title, severity, description)
    blocks = [
      {
        type: "header",
        text: { type: "plain_text", text: "Incident Declared" }
      },
      {
        type: "section",
        fields: [
          { type: "mrkdwn", text: "*Title:*\n#{title}" }
        ]
      }
    ]

    if severity.present?
      blocks[1][:fields] << { type: "mrkdwn", text: "*Severity:*\n#{severity.upcase}" }
    end

    if description.present?
      blocks << { type: "section", text: { type: "mrkdwn", text: "*Description:*\n#{description}" } }
    end

    @client.chat_postMessage(channel: channel_id, blocks: blocks)
  rescue Slack::Web::Api::Errors::SlackError => e
    Rails.logger.warn("[SlackChannelService] Failed to post message: #{e.message}")
  end
end
