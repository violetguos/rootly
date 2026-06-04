class Incident < ApplicationRecord
  SEVERITIES = %w[sev0 sev1 sev2].freeze

  validates :title, presence: true
  validates :creator, presence: true
  validates :status, presence: true, inclusion: { in: %w[declared resolved] }
  validates :severity, inclusion: { in: SEVERITIES }, allow_nil: true

  scope :ordered, -> { order(title: :asc) }

  def resolved?
    status == "resolved"
  end

  def resolution_time
    return unless resolved? && resolved_at.present?

    seconds = (resolved_at - created_at).to_i
    hours = seconds / 3600
    minutes = (seconds % 3600) / 60
    secs = seconds % 60
    format("%<hours>02d:%<minutes>02d:%<secs>02d", hours: hours, minutes: minutes, secs: secs)
  end
end
