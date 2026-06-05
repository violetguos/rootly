class SlackController < ApplicationController
  skip_before_action :verify_authenticity_token

  before_action :verify_slack_request

  def command
    command_text = params[:text]&.strip || ""
    channel_id = params[:channel_id]
    user_id = params[:user_id]

    if command_text.start_with?("declare")
      title = command_text.sub(/^declare\s+/, "").strip
      handle_declare(title, channel_id, user_id)
    elsif command_text == "resolve"
      handle_resolve(channel_id, user_id)
    else
      head :ok
    end
  end

  private

  def handle_declare(title, channel_id, user_id)
    render json: {
      response_type: "ephemeral",
      text: "Received! Declaring incident: #{title.presence || "(no title given)"}"
    }
  end

  def handle_resolve(channel_id, user_id)
    render json: {
      response_type: "ephemeral",
      text: "Received resolve command for this channel."
    }
  end

  def verify_slack_request
    return true if Rails.env.test?

    verifier = SlackRequestVerifier.new(
      signing_secret: ENV.fetch("SLACK_SIGNING_SECRET")
    )
    unless verifier.verify(request)
      head :unauthorized
    end
  end
end
