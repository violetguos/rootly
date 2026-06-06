class CreateIncidentEdits < ActiveRecord::Migration[8.1]
  def change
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
