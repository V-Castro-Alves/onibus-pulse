# 🚌 Onibus Pulse

> Bringing the heartbeat of the city to your pocket.

**Onibus Pulse** is a real-time transit tracker built with **Ruby on Rails 8 + Hotwire** (Turbo & Stimulus). It transforms raw data from [onibus.info](https://onibus.info) into a fast, mobile-first web app — so you can answer the only question that matters: *should I run, or grab a coffee?*

---

## ✨ Features

- **Route Discovery:** Live-filtered bus line search powered by Turbo Frames and Stimulus.
- **Direction & Stop Timeline:** Clean drill-down from route → direction → ordered stop timeline with bookmarkable, reloadable URLs.
- **Live ETA Engine:** Timezone-aware arrival countdowns merging scheduled stop times with live trip delays, auto-refreshing every 30 seconds via Hotwire.
- **JSON Endpoints:** Structured JSON responses on `/routes.json`, `/routes/list`, `/routes/:route_id.json`, `/stops/:shape_id`, and `/eta/:route_id/:shape_id/:stop_id.json`.
- **Natural-Language AI Assistant *(planned)*:** Built on top of the service layer using [RubyLLM](https://rubyllm.com/) tool calling.

---

## 🛠️ Tech Stack

| Layer | Technology |
|---|---|
| **Framework** | Ruby on Rails 8.1 (Ruby 3.4) |
| **Frontend** | Hotwire (Turbo + Stimulus) + Propshaft + Importmap |
| **Upstream Client** | Faraday + Ferrum (headless Chromium cookie refresh) |
| **Database / Cache** | SQLite3 + Solid Cache / Solid Queue / Solid Cable |
| **AI Layer *(planned)*** | RubyLLM (`RubyLLM::Tool` over `OnibusPulse::TransitService`) |

---

## 🏗️ Project Structure

```text
app/
├── controllers/
│   ├── routes_controller.rb      # Route search, grouped/flat JSON, directions
│   ├── shapes_controller.rb      # Ordered stops timeline & JSON
│   └── etas_controller.rb        # Live ETA view (Turbo Frame) & JSON
├── services/onibus_pulse/
│   ├── client.rb                 # Faraday HTTP client + Ferrum cookie refresh
│   ├── eta_calculator.rb         # Clock-injectable, timezone-aware ETA engine
│   └── transit_service.rb        # Domain facade + caching (future RubyLLM tool target)
├── javascript/controllers/
│   ├── search_controller.js      # Debounced Turbo Frame search
│   └── eta_poll_controller.js    # 30s Turbo Frame polling & manual refresh
└── views/
    ├── layouts/application.html.erb
    ├── routes/
    ├── shapes/
    └── etas/
```

---

## ▶️ Quick Start

### 🐳 Using Docker (Recommended)

```bash
docker compose up --build
```

- **App:** [http://localhost:3000](http://localhost:3000)

### 🧪 Running Checks & Tests

```bash
docker compose -f docker-compose.test.yml up --build --abort-on-container-exit --exit-code-from test test
```

This runs **RuboCop**, **Brakeman**, and the **Minitest** suite (`bin/rails db:test:prepare test`).
