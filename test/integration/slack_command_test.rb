require "test_helper"

class SlackCommandTest < ActionDispatch::IntegrationTest
  test "authorizes valid slack request" do
    post api_slack_command_path,
      params: "text=declare+test+incident&channel_id=C12345&user_id=U67890",
      headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

    assert_response :ok
  end

  test "declare command returns ephemeral response" do
    post api_slack_command_path,
      params: "text=declare+production+is+down&channel_id=C12345&user_id=U67890",
      headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

    assert_response :ok
    json = response.parsed_body
    assert_equal "ephemeral", json["response_type"]
    assert_includes json["text"], "production is down"
  end

  test "resolve command returns ephemeral response" do
    post api_slack_command_path,
      params: "text=resolve&channel_id=C12345&user_id=U67890",
      headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

    assert_response :ok
    json = response.parsed_body
    assert_equal "ephemeral", json["response_type"]
  end

  test "declare without title still responds" do
    post api_slack_command_path,
      params: "text=declare&channel_id=C12345&user_id=U67890",
      headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

    assert_response :ok
  end

  test "unknown command text returns ok" do
    post api_slack_command_path,
      params: "text=something+random&channel_id=C12345&user_id=U67890",
      headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

    assert_response :ok
  end
end
