require "test_helper"

class IncidentsFlowTest < ActionDispatch::IntegrationTest
  test "index lists incidents alphabetically by default" do
    get incidents_path
    assert_response :success

    titles = css_select("tbody tr").map { |row| row.css("td:first-child a").text.strip }
    assert_equal titles.sort, titles
  end

  test "can sort incidents by title descending" do
    get incidents_path(sort: "title", dir: "desc"),
        env: { "HTTP_ACCEPT" => "text/vnd.turbo-stream.html" }
    assert_response :success
  end

  test "can sort incidents by severity" do
    get incidents_path(sort: "severity", dir: "asc")
    assert_response :success
  end

  test "can sort incidents by created_at" do
    get incidents_path(sort: "created_at", dir: "desc")
    assert_response :success
  end

  test "show displays incident details" do
    incident = incidents(:db_timeout)
    get incident_path(incident)
    assert_response :success
    assert_select "h1", /database query timeout/i
  end

  test "create incident with valid params" do
    post incidents_path, params: {
      incident: {
        title: "New test outage",
        creator: "testuser",
        severity: "sev1",
        description: "Testing incident creation"
      }
    }
    follow_redirect!
    assert_response :success
    assert_select "td", /New test outage/
  end

  test "create incident requires title" do
    post incidents_path, params: {
      incident: { creator: "testuser", severity: "sev0" }
    }
    assert_response :unprocessable_entity
  end

  test "show displays resolution time for resolved incidents" do
    incident = incidents(:db_timeout)
    get incident_path(incident)

    assert_response :success
    assert_select "h3", "Time to resolve"
  end

  test "index shows severity badges" do
    get incidents_path
    assert_response :success

    Incident::SEVERITIES.each do |sev|
      assert_select "span", text: sev.upcase
    end
  end
end
