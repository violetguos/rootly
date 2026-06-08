require "test_helper"

class IncidentTest < ActiveSupport::TestCase
  test "valid with title and creator" do
    incident = Incident.new(title: "Test", creator: "alice")
    assert incident.valid?
  end

  test "invalid without title" do
    incident = Incident.new(creator: "alice")
    assert_not incident.valid?
    assert_includes incident.errors[:title], "can't be blank"
  end

  test "invalid without creator" do
    incident = Incident.new(title: "Test")
    assert_not incident.valid?
    assert_includes incident.errors[:creator], "can't be blank"
  end

  test "default status is declared" do
    incident = Incident.create!(title: "Test", creator: "alice")
    assert_equal "declared", incident.status
    assert_not incident.resolved?
  end

  test "severity must be valid" do
    incident = Incident.new(title: "Test", creator: "alice", severity: "sev99")
    assert_not incident.valid?
  end

  test "severity can be nil" do
    incident = Incident.new(title: "Test", creator: "alice", severity: nil)
    assert incident.valid?
  end

  test "resolution_time returns formatted string" do
    incident = Incident.new(
      title: "Test", creator: "alice", status: "resolved",
      created_at: 2.hours.ago, resolved_at: 1.hour.ago
    )
    assert_match /\d{2}:\d{2}:\d{2}/, incident.resolution_time
  end

  test "resolution_time returns nil for unresolved" do
    incident = Incident.new(title: "Test", creator: "alice", status: "declared")
    assert_nil incident.resolution_time
    incident.status = "acknowledged"
    assert_nil incident.resolution_time
  end

  test "acknowledged status is valid" do
    incident = Incident.new(title: "Test", creator: "alice", status: "acknowledged")
    assert incident.valid?
    assert incident.acknowledged?
    assert_not incident.resolved?
  end

  test "ordered scope sorts by title ascending" do
    incidents(:db_timeout).tap { |i| i.update!(title: "Z") }
    incidents(:slack_lag).tap { |i| i.update!(title: "A") }

    ordered = Incident.ordered
    assert_equal "A", ordered.first.title
    assert_equal "Z", ordered.last.title
  end

  test "scopes work" do
    assert_equal 3, Incident.resolved.count
    assert_equal 2, Incident.declared.count
    assert_equal 0, Incident.acknowledged.count
    assert_equal 2, Incident.active.count
  end
end
