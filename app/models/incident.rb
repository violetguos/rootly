class Incident < ApplicationRecord
  has_many :incident_edits, dependent: :destroy

  validates :title, presence: true
  validates :creator, presence: true
  validates :status, presence: true, inclusion: { in: %w[declared acknowledged resolved] }
  validates :severity, inclusion: { in: Severity.values }, allow_nil: true

  scope :ordered, -> { order(title: :asc) }

  scope :resolved, -> { where(status: "resolved") }
  scope :acknowledged, -> { where(status: "acknowledged") }
  scope :declared, -> { where(status: "declared") }
  scope :active, -> { where(status: %w[declared acknowledged]) }
  # eniornment variable includion in %w[test production]
  scope :test, -> { where(test: true) }
  scope :not_test, -> { where(test: false) }

  def self.average_resolution_time
    seconds = resolved.not_test
      .where.not(resolved_at: nil)
      .average("EXTRACT(EPOCH FROM (resolved_at - created_at))")
    return nil unless seconds

    total = seconds.to_i
    hours = total / 3600
    minutes = (total % 3600) / 60
    secs = total % 60
    format("%<hours>02d:%<minutes>02d:%<secs>02d", hours: hours, minutes: minutes, secs: secs)
  end

  def self.daily_active_count
    # include incidnets of all status, including resolved
    declared.not_test.where("created_at >= ?", Time.current.beginning_of_day).count
  end

  def resolved?
    status == "resolved"
  end

  def acknowledged?
    status == "acknowledged"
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
