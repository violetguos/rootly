require "test_helper"

class SlackCommandTest < ActionDispatch::IntegrationTest
  test "authorizes valid slack request" do
    post api_slack_command_path,
      params: "text=hello&channel_id=C12345&user_id=U67890",
      headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

    assert_response :ok
  end

  test "declare command opens a modal" do
    post api_slack_command_path,
      params: "text=declare+production+is+down&channel_id=C12345&user_id=U67890&trigger_id=T12345",
      headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

    assert_response :ok
    assert response.body.blank?
  end

  test "resolve command resolves active incident in channel" do
    incident = incidents(:worker_pool)
    assert_equal "declared", incident.status

    post api_slack_command_path,
      params: "text=resolve&channel_id=C12345&user_id=U67890&response_url=https://hooks.slack.com/respond",
      headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

    assert_response :ok
    json = response.parsed_body
    assert_equal "ephemeral", json["response_type"]
    assert_includes json["text"], "Background job worker pool exhaustion"

    incident.reload
    assert_equal "resolved", incident.status
    assert incident.resolved_at.present?
    assert incident.resolution_time.present?
  end

  test "resolve command returns error for channel without active incident" do
    post api_slack_command_path,
      params: "text=resolve&channel_id=C99999&user_id=U67890",
      headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

    assert_response :ok
    json = response.parsed_body
    assert_equal "ephemeral", json["response_type"]
    assert_includes json["text"], "not associated with an active incident"
  end

  test "declare without title opens modal" do
    post api_slack_command_path,
      params: "text=declare&channel_id=C12345&user_id=U67890&trigger_id=T12345",
      headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

    assert_response :ok
  end

  test "update command opens modal for active incident in channel" do
    incident = incidents(:worker_pool)
    assert_equal "declared", incident.status

    post api_slack_command_path,
      params: "text=update&channel_id=C12345&user_id=U67890&trigger_id=T12345&response_url=https://hooks.slack.com/respond",
      headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

    assert_response :ok
    assert response.body.blank?
  end

  test "update command returns error for channel without active incident" do
    post api_slack_command_path,
      params: "text=update&channel_id=C99999&user_id=U67890&trigger_id=T12345",
      headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

    assert_response :ok
    json = response.parsed_body
    assert_equal "ephemeral", json["response_type"]
    assert_includes json["text"], "not associated with an active incident"
  end

  test "resolve command resolves acknowledged incident in channel" do
    incident = incidents(:worker_pool)
    incident.update!(status: "acknowledged")
    assert_equal "acknowledged", incident.status

    post api_slack_command_path,
      params: "text=resolve&channel_id=C12345&user_id=U67890&response_url=https://hooks.slack.com/respond",
      headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

    assert_response :ok
    incident.reload
    assert_equal "resolved", incident.status
  end

  test "unknown command text returns ok" do
    post api_slack_command_path,
      params: "text=something+random&channel_id=C12345&user_id=U67890",
      headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

    assert_response :ok
  end

  test "modal submission creates an incident and slack channel" do
    payload = {
      type: "view_submission",
      user: { id: "U67890" },
      view: {
        callback_id: "declare_incident",
        private_metadata: { channel_id: "C12345", user_id: "U67890" }.to_json,
        state: {
          values: {
            title: { title_input: { value: "Production is down" } },
            severity: { severity_select: { selected_option: { value: "sev1" } } },
            description: { description_input: { value: "Database overloaded" } }
          }
        }
      }
    }

    assert_difference -> { Incident.count }, 1 do
      post api_slack_action_path,
        params: { payload: payload.to_json },
        headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }
    end

    assert_response :ok
    assert_equal({ "response_action" => "clear" }, response.parsed_body)

    incident = Incident.last
    assert_equal "Production is down", incident.title
    assert_equal "sev1", incident.severity
    assert_equal "Database overloaded", incident.description
    assert_equal "U67890", incident.creator
    assert_equal "declared", incident.status
  end

  test "modal submission with missing title returns errors" do
    payload = {
      type: "view_submission",
      user: { id: "U67890" },
      view: {
        callback_id: "declare_incident",
        private_metadata: { channel_id: "C12345", user_id: "U67890" }.to_json,
        state: {
          values: {
            title: { title_input: { value: "" } },
            severity: { severity_select: { selected_option: nil } },
            description: { description_input: { value: nil } }
          }
        }
      }
    }

    post api_slack_action_path,
      params: { payload: payload.to_json },
      headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

    assert_response :ok
    json = response.parsed_body
    assert_equal "errors", json["response_action"]
    assert json["errors"].present?
  end

  test "update submission transitions declared incident to acknowledged" do
    incident = incidents(:worker_pool)
    assert_equal "declared", incident.status

    payload = {
      type: "view_submission",
      user: { id: "U67890" },
      view: {
        callback_id: "update_incident",
        private_metadata: { incident_id: incident.id, user_id: "U99999", response_url: "https://hooks.slack.com/respond" }.to_json,
        state: {
          values: {
            title: { title_input: { value: "Updated title" } },
            severity: { severity_select: { selected_option: { value: incident.severity } } },
            description: { description_input: { value: incident.description } }
          }
        }
      }
    }

    post api_slack_action_path,
      params: { payload: payload.to_json },
      headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

    assert_response :ok

    incident.reload
    assert_equal "acknowledged", incident.status
    assert_equal "Updated title", incident.title
  end

  test "update submission does not change acknowledged status on subsequent updates" do
    incident = incidents(:worker_pool)
    incident.update!(status: "acknowledged")

    payload = {
      type: "view_submission",
      user: { id: "U67890" },
      view: {
        callback_id: "update_incident",
        private_metadata: { incident_id: incident.id, user_id: "U99999", response_url: "https://hooks.slack.com/respond" }.to_json,
        state: {
          values: {
            title: { title_input: { value: "Second update" } },
            severity: { severity_select: { selected_option: { value: incident.severity } } },
            description: { description_input: { value: incident.description } }
          }
        }
      }
    }

    post api_slack_action_path,
      params: { payload: payload.to_json },
      headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

    assert_response :ok

    incident.reload
    assert_equal "acknowledged", incident.status
  end

  test "update submission updates incident and creates edit record" do
    incident = incidents(:worker_pool)
    assert_equal "Background job worker pool exhaustion", incident.title
    assert_equal "sev2", incident.severity

    payload = {
      type: "view_submission",
      user: { id: "U67890" },
      view: {
        callback_id: "update_incident",
        private_metadata: { incident_id: incident.id, user_id: "U99999", response_url: "https://hooks.slack.com/respond" }.to_json,
        state: {
          values: {
            title: { title_input: { value: "Updated title" } },
            severity: { severity_select: { selected_option: { value: "sev1" } } },
            description: { description_input: { value: "Updated description" } }
          }
        }
      }
    }

    assert_difference -> { IncidentEdit.count }, 1 do
      assert_no_difference -> { Incident.count } do
        post api_slack_action_path,
          params: { payload: payload.to_json },
          headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }
      end
    end

    assert_response :ok
    assert_equal({ "response_action" => "clear" }, response.parsed_body)

    incident.reload
    assert_equal "Updated title", incident.title
    assert_equal "sev1", incident.severity
    assert_equal "Updated description", incident.description

    edit = incident.incident_edits.last
    assert_equal "U99999", edit.editor_id
    assert_equal "Updated title", edit.diff["title"]["to"]
    assert_equal "Background job worker pool exhaustion", edit.diff["title"]["from"]
    assert_equal "sev1", edit.diff["severity"]["to"]
    assert_equal "sev2", edit.diff["severity"]["from"]
  end

  test "update submission with no changes does not create edit record" do
    incident = incidents(:worker_pool)

    payload = {
      type: "view_submission",
      user: { id: "U67890" },
      view: {
        callback_id: "update_incident",
        private_metadata: { incident_id: incident.id, user_id: "U99999", response_url: "https://hooks.slack.com/respond" }.to_json,
        state: {
          values: {
            title: { title_input: { value: incident.title } },
            severity: { severity_select: { selected_option: { value: incident.severity } } },
            description: { description_input: { value: incident.description } }
          }
        }
      }
    }

    assert_no_difference -> { IncidentEdit.count } do
      post api_slack_action_path,
        params: { payload: payload.to_json },
        headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }
    end

    assert_response :ok
  end

  test "non view_submission payload returns ok" do
    payload = {
      type: "block_actions",
      user: { id: "U67890" }
    }

    post api_slack_action_path,
      params: { payload: payload.to_json },
      headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded" }

    assert_response :ok
    assert response.body.blank?
  end
end
