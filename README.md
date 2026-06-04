# Rootly

A simplified incident management Slack bot — stage 1 MVP: Rails + PostgreSQL web UI.

## Prerequisites

- Ruby 3+ (tested on 4.0.5)
- Docker (for PostgreSQL)
- Bundler

## Setup

```bash
# Start PostgreSQL
docker run -d --name rootly-db \
  -e POSTGRES_PASSWORD=rootly_dev \
  -e POSTGRES_DB=rootly_development \
  -p 5432:5432 \
  postgres:16-alpine

# Install dependencies
bundle install

# Create and migrate database
bin/rails db:create db:migrate

# Seed with 5 mock incidents
bin/rails db:seed
```

## Run

```bash
bin/rails server
```

Open http://localhost:3000

## Tests

```bash
bin/rails test
```

## Seed Data

Mock incidents are serialized in `db/data/seed_incidents.json` and loaded via `db/seeds.rb`.

## Stage 2 Path

The `POST /incidents` endpoint and model are structured to accept JSON, making it straightforward to wire up Slack slash commands via `bolt_rb` or `slack-ruby-bot-server-events` in stage 2.
