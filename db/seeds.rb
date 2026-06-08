incidents = [
  {
    title: "Production database query timeout",
    description: "Customer-facing dashboard returning 503 errors due to slow queries on the orders table",
    severity: "sev0",
    creator: "alice",
    status: "resolved",
    resolved_at: 45.minutes.ago,
    created_at: 2.hours.ago,
    environment: "test"
  },
  {
    title: "Slack notification delivery lag",
    description: "Alert notifications delayed by up to 5 minutes across all channels",
    severity: "sev1",
    creator: "bob",
    status: "declared",
    created_at: 30.minutes.ago,
    environment: "test"
  },
  {
    title: "Login page SSL certificate expired",
    description: "Users unable to authenticate via SSO — certificate rotation stalled",
    severity: "sev1",
    creator: "charlie",
    status: "resolved",
    resolved_at: 3.hours.ago,
    created_at: 5.hours.ago,
    environment: "test"
  },
  {
    title: "Background job worker pool exhaustion",
    description: "Sidekiq queue backed up to 12k jobs after a deployment without scaling",
    severity: "sev2",
    creator: "alice",
    status: "declared",
    created_at: 10.minutes.ago,
    environment: "test"
  },
  {
    title: "API rate limiter false positives",
    description: "Legitimate traffic from partner integrations being throttled due to over-aggressive rate limiter config",
    severity: "sev2",
    creator: "diana",
    status: "resolved",
    resolved_at: 1.day.ago,
    created_at: 2.days.ago,
    environment: "test"
  }
]

Incident.create!(incidents)
puts "Seeded #{Incident.count} incidents."
