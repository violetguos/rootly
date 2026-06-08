class SlackController < ApplicationController
  skip_before_action :verify_authenticity_token

  before_action :verify_slack_request

  def command
    command_text = params[:text]&.strip || ""
    channel_id = params[:channel_id]
    user_id = params[:user_id]
    trigger_id = params[:trigger_id]
    response_url = params[:response_url]

    if command_text.start_with?("declare")
      title = command_text.sub(/^declare\s*/, "").strip.presence
      handle_declare(title: title, channel_id: channel_id, user_id: user_id, trigger_id: trigger_id, response_url: response_url)
    elsif command_text == "resolve"
      handle_resolve(channel_id: channel_id, user_id: user_id, response_url: response_url)
    elsif command_text == "update"
      handle_update(channel_id: channel_id, user_id: user_id, trigger_id: trigger_id, response_url: response_url)
    else
      head :ok
    end
  end

  def action
    payload = JSON.parse(params[:payload])
    return head :ok unless payload["type"] == "view_submission"

    view = payload["view"]
    metadata = JSON.parse(view["private_metadata"])
    values = view.dig("state", "values")

    if view["callback_id"] == "update_incident"
      handle_update_submission(metadata: metadata, values: values)
    else
      handle_declare_submission(metadata: metadata, values: values)
    end
  end

  private

  def handle_declare_submission(metadata:, values:)
    incident = Incident.new(
      title: values.dig("title", "title_input", "value"),
      severity: values.dig("severity", "severity_select", "selected_option", "value"),
      description: values.dig("description", "description_input", "value"),
      creator: metadata["user_id"],
      status: "declared"
    )

    if incident.save
      channel_id = SlackChannelService.new.create_incident_channel(
        title: incident.title,
        severity: incident.severity,
        description: incident.description,
        creator_id: incident.creator
      )
      incident.update(slack_channel_id: channel_id) if channel_id.present?

      if channel_id.present?
        SlackChannelService.new.post_broadcast_message(
          incident_channel_id: channel_id,
          title: incident.title,
          severity: incident.severity
        )
      end

      SlackModalService.new.post_declare_confirmation(
        response_url: metadata["response_url"],
        title: incident.title
      )
      render json: { response_action: "clear" }
    else
      render json: {
        response_action: "errors",
        errors: incident.errors.each_with_object({}) { |err, h| h[err.attribute.to_s] = err.message }
      }
    end
  end

  def handle_update_submission(metadata:, values:)
    incident = Incident.find(metadata["incident_id"])
    new_title = values.dig("title", "title_input", "value")
    new_severity = values.dig("severity", "severity_select", "selected_option", "value")
    new_description = values.dig("description", "description_input", "value")

    diff = {}
    diff["title"] = { from: incident.title, to: new_title } if new_title != incident.title
    diff["severity"] = { from: incident.severity, to: new_severity } if new_severity != incident.severity
    diff["description"] = { from: incident.description.presence, to: new_description.presence } if new_description != incident.description

    Incident.transaction do
      updates = { title: new_title, severity: new_severity, description: new_description }
      updates[:status] = "acknowledged" if incident.status == "declared"
      incident.update!(updates)
      incident.incident_edits.create!(editor_id: metadata["user_id"], diff: diff) if diff.present?
    end

    SlackModalService.new.post_update_confirmation(
      response_url: metadata["response_url"],
      title: incident.title
    )
    render json: { response_action: "clear" }
  rescue ActiveRecord::RecordNotFound
    render json: {
      response_action: "errors",
      errors: { incident: "Incident not found" }
    }
  rescue ActiveRecord::RecordInvalid => e
    render json: {
      response_action: "errors",
      errors: e.record.errors.each_with_object({}) { |err, h| h[err.attribute.to_s] = err.message }
    }
  end

  def handle_declare(title:, channel_id:, user_id:, trigger_id:, response_url:)
    SlackModalService.new.open_declare_modal(
      trigger_id: trigger_id,
      channel_id: channel_id,
      user_id: user_id,
      response_url: response_url,
      title: title
    )
    head :ok
  end

  def handle_update(channel_id:, user_id:, trigger_id:, response_url:)
    incident = Incident.find_by(slack_channel_id: channel_id, status: %w[declared acknowledged])

    unless incident
      return render json: {
        response_type: "ephemeral",
        text: "This channel is not associated with an active incident."
      }
    end

    SlackModalService.new.open_update_modal(
      trigger_id: trigger_id,
      incident: incident,
      user_id: user_id,
      response_url: response_url
    )
    head :ok
  end

  def handle_resolve(channel_id:, user_id:, response_url:)
    incident = Incident.find_by(slack_channel_id: channel_id, status: %w[declared acknowledged])

    unless incident
      return render json: {
        response_type: "ephemeral",
        text: "This channel is not associated with an active incident."
      }
    end

    incident.update!(status: "resolved", resolved_at: Time.current)

    service = SlackChannelService.new
    service.post_resolution_message(
      channel_id: incident.slack_channel_id,
      title: incident.title,
      severity: incident.severity,
      resolution_time: incident.resolution_time
    )
    service.archive_channel(incident.slack_channel_id)

    render json: {
      response_type: "ephemeral",
      text: "Incident \"#{incident.title}\" resolved. Resolution time: #{incident.resolution_time}"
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
