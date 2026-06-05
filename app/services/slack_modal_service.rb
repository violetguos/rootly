class SlackModalService
  def initialize
    @client = Slack::Web::Client.new(token: ENV.fetch("SLACK_BOT_TOKEN"))
  end

  def open_declare_modal(trigger_id:, channel_id:, user_id:, title: nil)
    return if Rails.env.test?
    @client.views_open(
      trigger_id: trigger_id,
      view: declare_modal_view(channel_id: channel_id, user_id: user_id, prefilled_title: title)
    )
  end

  private

  def declare_modal_view(channel_id:, user_id:, prefilled_title: nil)
    {
      type: "modal",
      callback_id: "declare_incident",
      title: { type: "plain_text", text: "Declare Incident" },
      submit: { type: "plain_text", text: "Declare" },
      close: { type: "plain_text", text: "Cancel" },
      private_metadata: { channel_id: channel_id, user_id: user_id }.to_json,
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
          label: { type: "plain_text", text: "Severity" },
          element: {
            type: "static_select",
            action_id: "severity_select",
            placeholder: { type: "plain_text", text: "Select severity" },
            options: [
              { text: { type: "plain_text", text: "SEV0 - Critical" }, value: "sev0" },
              { text: { type: "plain_text", text: "SEV1 - Major" }, value: "sev1" },
              { text: { type: "plain_text", text: "SEV2 - Minor" }, value: "sev2" }
            ]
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
