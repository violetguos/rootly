class Incident < ApplicationRecord
  has_many :incident_edits, dependent: :destroy

  validates :title, presence: true
  validates :creator, presence: true
  validates :status, presence: true, inclusion: { in: %w[declared acknowledged resolved] }
  validates :severity, inclusion: { in: Severity.values }, allow_nil: true
  validates :environment, inclusion: { in: %w[test production] }, allow_nil: true

  scope :ordered, -> { order(title: :asc) }

  scope :resolved, -> { where(status: "resolved") }
  scope :acknowledged, -> { where(status: "acknowledged") }
  scope :declared, -> { where(status: "declared") }
  scope :active, -> { where(status: %w[declared acknowledged]) }
  scope :production, -> { where(environment: "production") }
  scope :test_env, -> { where(environment: "test") }

  def self.average_resolution_time
    seconds = resolved.production
      .where.not(resolved_at: nil)
      .average("EXTRACT(EPOCH FROM (resolved_at - created_at))")
    return nil unless seconds

    total = seconds.to_i
    hours = total / 3600
    minutes = (total % 3600) / 60
    secs = total % 60
    format("%<hours>02d:%<minutes>02d:%<secs>02d", hours: hours, minutes: minutes, secs: secs)
  end

  def self.average_daily_count
    total = production.count
    return 0 if total.zero?
    first = production.minimum(:created_at)
    days = ((Time.current - first) / 1.day).ceil
    days = 1 if days < 1
    total / days
  end

  def resolved?
    status == "resolved"
  end

  def acknowledged?
    status == "acknowledged"
  end

  def test?
    environment == "test"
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
