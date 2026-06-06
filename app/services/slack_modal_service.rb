class SlackModalService
  def initialize
    @client = Slack::Web::Client.new(token: ENV.fetch("SLACK_BOT_TOKEN"))
    @http_client = Faraday.new
  end

  def open_declare_modal(trigger_id:, channel_id:, user_id:, response_url:, title: nil)
    return if Rails.env.test?
    @client.views_open(
      trigger_id: trigger_id,
      view: declare_modal_view(channel_id: channel_id, user_id: user_id, response_url: response_url, prefilled_title: title)
    )
  end

  def open_update_modal(trigger_id:, incident:, user_id:, response_url:)
    return if Rails.env.test?
    @client.views_open(
      trigger_id: trigger_id,
      view: update_modal_view(incident: incident, user_id: user_id, response_url: response_url)
    )
  end

  SEVERITY_LABELS = {
    "sev0" => "SEV0 - Critical",
    "sev1" => "SEV1 - Major",
    "sev2" => "SEV2 - Minor"
  }.freeze

  def post_update_confirmation(response_url:, title:)
    return if Rails.env.test?
    @http_client.post(response_url) do |req|
      req.headers["Content-Type"] = "application/json"
      req.body = {
        response_type: "ephemeral",
        text: "Incident \"#{title}\" updated."
      }.to_json
    end
  end

  def post_declare_confirmation(response_url:, title:)
    return if Rails.env.test?
    @http_client.post(response_url) do |req|
      req.headers["Content-Type"] = "application/json"
      req.body = {
        response_type: "ephemeral",
        text: "Received! Declaring incident: #{title.presence || '(no title given)'}"
      }.to_json
    end
  end

  private

  def severity_options
    SEVERITY_LABELS.map { |value, label| { text: { type: "plain_text", text: label }, value: value } }
  end

  def update_modal_view(incident:, user_id:, response_url:)
    severity_element = {
      type: "static_select",
      action_id: "severity_select",
      placeholder: { type: "plain_text", text: "Select severity" },
      options: severity_options
    }
    severity_element[:initial_option] = { text: { type: "plain_text", text: SEVERITY_LABELS[incident.severity] }, value: incident.severity } if incident.severity

    {
      type: "modal",
      callback_id: "update_incident",
      title: { type: "plain_text", text: "Update Incident" },
      submit: { type: "plain_text", text: "Update" },
      close: { type: "plain_text", text: "Cancel" },
      private_metadata: { incident_id: incident.id, user_id: user_id, response_url: response_url }.to_json,
      blocks: [
        {
          type: "input",
          block_id: "title",
          label: { type: "plain_text", text: "Title" },
          element: {
            type: "plain_text_input",
            action_id: "title_input",
            initial_value: incident.title
          }
        },
        {
          type: "input",
          block_id: "severity",
          optional: true,
          label: { type: "plain_text", text: "Severity" },
          element: severity_element
        },
        {
          type: "input",
          block_id: "description",
          label: { type: "plain_text", text: "Description" },
          optional: true,
          element: {
            type: "plain_text_input",
            action_id: "description_input",
            multiline: true,
            placeholder: { type: "plain_text", text: "Describe the incident (optional)" },
            initial_value: incident.description.presence || ""
          }
        }
      ]
    }
  end

  def declare_modal_view(channel_id:, user_id:, response_url:, prefilled_title: nil)
    {
      type: "modal",
      callback_id: "declare_incident",
      title: { type: "plain_text", text: "Declare Incident" },
      submit: { type: "plain_text", text: "Declare" },
      close: { type: "plain_text", text: "Cancel" },
      private_metadata: { channel_id: channel_id, user_id: user_id, response_url: response_url }.to_json,
      blocks: [
        {
          type: "input",
          block_id: "title",
          label: { type: "plain_text", text: "Title" },
          element: {
            type: "plain_text_input",
            action_id: "title_input",
            initial_value: prefilled_title.presence || ""
          }
        },
        {
          type: "input",
          block_id: "severity",
          optional: true,
          label: { type: "plain_text", text: "Severity" },
          element: {
            type: "static_select",
            action_id: "severity_select",
            placeholder: { type: "plain_text", text: "Select severity" },
            options: severity_options
          }
        },
        {
          type: "input",
          block_id: "description",
          label: { type: "plain_text", text: "Description" },
          optional: true,
          element: {
            type: "plain_text_input",
            action_id: "description_input",
            multiline: true,
            placeholder: { type: "plain_text", text: "Describe the incident (optional)" }
          }
        }
      ]
    }
  end
end
