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

  def archive_channel(channel_id)
    return if @skip_api
    return unless channel_id.present?

    @client.conversations_archive(channel: channel_id)
  rescue Slack::Web::Api::Errors::SlackError => e
    Rails.logger.error("[SlackChannelService] Failed to archive channel: #{e.message}")
    nil
  end

  BROADCAST_CHANNEL_ID = "C0B87KTJH19"

  def post_broadcast_message(incident_channel_id:, title:, severity: nil)
    return if @skip_api

    begin
      @client.conversations_join(channel: BROADCAST_CHANNEL_ID)
    rescue Slack::Web::Api::Errors::SlackError
      Rails.logger.warn("[SlackChannelService] Failed to join broadcast channel, attempting to post anyway")
    end

    blocks = [
      {
        type: "header",
        text: { type: "plain_text", text: "Incident Declared" }
      },
      {
        type: "section",
        text: {
          type: "mrkdwn",
          text: "A new incident has been declared in <##{incident_channel_id}>."
        }
      },
      {
        type: "section",
        fields: [
          { type: "mrkdwn", text: "*Title:*\n#{title}" }
        ]
      }
    ]

    if (sev = Severity.from(severity))
      blocks[2][:fields] << { type: "mrkdwn", text: "*Severity:*\n#{sev.label}" }
    end

    @client.chat_postMessage(channel: BROADCAST_CHANNEL_ID, blocks: blocks)
  rescue Slack::Web::Api::Errors::SlackError => e
    Rails.logger.warn("[SlackChannelService] Failed to post broadcast: #{e.message}")
  end

  def post_resolution_message(channel_id:, title:, severity: nil, resolution_time: nil)
    return if @skip_api
    return unless channel_id.present?

    blocks = [
      {
        type: "header",
        text: { type: "plain_text", text: "Incident Resolved" }
      },
      {
        type: "section",
        fields: [
          { type: "mrkdwn", text: "*Title:*\n#{title}" }
        ]
      }
    ]

    if (sev = Severity.from(severity))
      blocks[1][:fields] << { type: "mrkdwn", text: "*Severity:*\n#{sev.label}" }
    end

    if resolution_time.present?
      blocks[1][:fields] << { type: "mrkdwn", text: "*Resolution time:*\n#{resolution_time}" }
    end

    @client.chat_postMessage(channel: channel_id, blocks: blocks)
  rescue Slack::Web::Api::Errors::SlackError => e
    Rails.logger.warn("[SlackChannelService] Failed to post resolution message: #{e.message}")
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

    if (sev = Severity.from(severity))
      blocks[1][:fields] << { type: "mrkdwn", text: "*Severity:*\n#{sev.label}" }
    end

    if description.present?
      blocks << { type: "section", text: { type: "mrkdwn", text: "*Description:*\n#{description}" } }
    end

    @client.chat_postMessage(channel: channel_id, blocks: blocks)
  rescue Slack::Web::Api::Errors::SlackError => e
    Rails.logger.warn("[SlackChannelService] Failed to post message: #{e.message}")
  end
end
