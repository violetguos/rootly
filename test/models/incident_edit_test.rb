require "test_helper"

class IncidentEditTest < ActiveSupport::TestCase
  test "valid with incident, editor_id, and diff" do
    edit = IncidentEdit.new(
      incident: incidents(:worker_pool),
      editor_id: "U67890",
      diff: { "title" => { "from" => "Old", "to" => "New" } }
    )
    assert edit.valid?
  end

  test "invalid without editor_id" do
    edit = IncidentEdit.new(
      incident: incidents(:worker_pool),
      diff: { "title" => { "from" => "Old", "to" => "New" } }
    )
    assert_not edit.valid?
    assert_includes edit.errors[:editor_id], "can't be blank"
  end

  test "invalid without diff" do
    edit = IncidentEdit.new(incident: incidents(:worker_pool), editor_id: "U67890")
    assert_not edit.valid?
    assert_includes edit.errors[:diff], "can't be blank"
  end

  test "belongs to an incident" do
    edit = incident_edits(:title_edit)
    assert_equal incidents(:worker_pool), edit.incident
  end

  test "stores diff as jsonb" do
    edit = incident_edits(:severity_edit)
    assert_equal "sev0", edit.diff["severity"]["from"]
    assert_equal "sev2", edit.diff["severity"]["to"]
  end

  test "diff with multiple fields" do
    edit = IncidentEdit.create!(
      incident: incidents(:worker_pool),
      editor_id: "U67890",
      diff: {
        "title" => { "from" => "Old", "to" => "New" },
        "severity" => { "from" => "sev0", "to" => "sev1" }
      }
    )
    assert_equal 2, edit.diff.keys.size
    assert_equal "New", edit.diff["title"]["to"]
    assert_equal "sev1", edit.diff["severity"]["to"]
  end

  test "destroying incident cascades to its edits" do
    assert_difference -> { IncidentEdit.count }, -IncidentEdit.where(incident: incidents(:worker_pool)).count do
      incidents(:worker_pool).destroy
    end
  end
end
