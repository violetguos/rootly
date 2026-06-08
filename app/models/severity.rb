class Severity
  include Comparable

  attr_reader :value, :label, :bg_color, :text_color

  def initialize(value:, label:, bg_color:, text_color:)
    @value = value
    @label = label
    @bg_color = bg_color
    @text_color = text_color
  end

  ALL = [
    new(value: "sev0", label: "SEV0 - Critical", bg_color: "#fef2f2", text_color: "#dc2626"),
    new(value: "sev1", label: "SEV1 - Major", bg_color: "#fffbeb", text_color: "#d97706"),
    new(value: "sev2", label: "SEV2 - Minor", bg_color: "#f0f9ff", text_color: "#2563eb")
  ].freeze

  def self.all = ALL
  def self.values = ALL.map(&:value)

  def self.from(value)
    ALL.find { |s| s.value == value } if value.present?
  end

  def to_s = @value

  def <=>(other)
    @value <=> other.value
  end
end
