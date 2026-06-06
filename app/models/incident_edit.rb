class IncidentEdit < ApplicationRecord
  belongs_to :incident

  validates :editor_id, presence: true
  validates :diff, presence: true
end
