class ConvertIncidentEditsToJsonb < ActiveRecord::Migration[8.1]
  def up
    drop_table :incident_edits

    create_table :incident_edits do |t|
      t.references :incident, null: false, foreign_key: true
      t.string :editor_id, null: false
      t.jsonb :diff, null: false, default: {}

      t.timestamps
    end

    add_index :incident_edits, [ :incident_id, :created_at ]
  end

  def down
    drop_table :incident_edits

    create_table :incident_edits do |t|
      t.references :incident, null: false, foreign_key: true
      t.string :editor_id, null: false
      t.string :field, null: false
      t.text :old_value
      t.text :new_value

      t.timestamps
    end
  end
end
