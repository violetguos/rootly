require "test_helper"

class SlackChannelServiceTest < ActiveSupport::TestCase
  test "creates channel with sanitized name" do
    calls = []
    client = mock_client(
      ->(name:, is_private:) {
        calls << [ :conversations_create, name, is_private ]
        { "channel" => { "id" => "C01234ABCDEF" } }
      },
      ->(channel:, users:) {
        calls << [ :conversations_invite, channel, users ]
        {}
      },
      ->(channel:, blocks:) {
        calls << [ :chat_postMessage, channel, blocks ]
        {}
      }
    )

    service = SlackChannelService.new(client: client, skip_api: false)
    result = service.create_incident_channel(
      title: "Production is down",
      severity: "sev1",
      description: "Database overloaded",
      creator_id: "U67890"
    )

    assert_equal "C01234ABCDEF", result
    assert_equal 3, calls.length
    assert_equal :conversations_create, calls[0][0]
    assert_equal "inc-production-is-down", calls[0][1]
  end

  test "sanitizes channel name" do
    captured_name = nil
    client = mock_client(
      ->(name:, is_private:) { captured_name = name; { "channel" => { "id" => "C01234" } } },
      ->(channel:, users:) { {} },
      ->(channel:, blocks:) { {} }
    )

    service = SlackChannelService.new(client: client, skip_api: false)
    service.create_incident_channel(
      title: "Uh oh!!! Something broke!!!",
      severity: nil,
      description: nil,
      creator_id: "U11111"
    )

    assert_equal "inc-uh-oh-something-broke", captured_name
  end

  test "returns nil when title is blank" do
    service = SlackChannelService.new(client: mock_client, skip_api: false)
    result = service.create_incident_channel(title: "", creator_id: "U11111")
    assert_nil result
  end

  test "returns nil on api error" do
    error_client = Object.new
    error_client.define_singleton_method(:conversations_create) { |**| raise Slack::Web::Api::Errors::SlackError.new("channel_not_found") }

    service = SlackChannelService.new(client: error_client, skip_api: false)
    result = service.create_incident_channel(title: "Production is down", creator_id: "U67890")

    assert_nil result
  end

  private

  def mock_client(create_fn = nil, invite_fn = nil, message_fn = nil)
    client = Object.new
    client.define_singleton_method(:conversations_create) { |**kw| create_fn ? create_fn.call(**kw) : { "channel" => { "id" => "C_TEST" } } }
    client.define_singleton_method(:conversations_invite) { |**kw| invite_fn ? invite_fn.call(**kw) : {} }
    client.define_singleton_method(:chat_postMessage) { |**kw| message_fn ? message_fn.call(**kw) : {} }
    client
  end
end
