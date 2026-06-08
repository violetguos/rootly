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

  def update_modal_view(incident:, user_id:, response_url:)
    {
      type: "modal",
      callback_id: "update_incident",
      title: { type: "plain_text", text: "Update Incident" },
      submit: { type: "plain_text", text: "Update" },
      close: { type: "plain_text", text: "Cancel" },
      private_metadata: { incident_id: incident.id, user_id: user_id, response_url: response_url }.to_json,
      blocks: [
        title_input_block(value: incident.title),
        severity_input_block(initial_value: incident.severity),
        description_input_block(initial_value: incident.description.presence || "")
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
        title_input_block(value: prefilled_title.presence || ""),
        severity_input_block,
        description_input_block
      ]
    }
  end

  def severity_select_element(initial_value: nil)
    element = {
      type: "static_select",
      action_id: "severity_select",
      placeholder: { type: "plain_text", text: "Select severity" },
      options: Severity.all.map { |s| { text: { type: "plain_text", text: s.label }, value: s.value } }
    }
    if initial_value
      severity = Severity.from(initial_value)
      element[:initial_option] = { text: { type: "plain_text", text: severity.label }, value: severity.value }
    end
    element
  end

  def title_input_block(value: "")
    {
      type: "input",
      block_id: "title",
      label: { type: "plain_text", text: "Title" },
      element: { type: "plain_text_input", action_id: "title_input", initial_value: value }
    }
  end

  def severity_input_block(initial_value: nil)
    {
      type: "input",
      block_id: "severity",
      optional: true,
      label: { type: "plain_text", text: "Severity" },
      element: severity_select_element(initial_value: initial_value)
    }
  end

  def description_input_block(initial_value: nil)
    block = {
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
    block[:element][:initial_value] = initial_value if initial_value
    block
  end
end
