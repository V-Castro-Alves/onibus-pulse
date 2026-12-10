# 🚌 Onibus Pulse

> Bringing the heartbeat of the city to your pocket.

**Onibus Pulse** is a proactive real-time bus tracker built with **Ruby on Rails 8 + Hotwire** (Turbo & Stimulus). Instead of passively checking [onibus.info](https://onibus.info) every day for the same bus at the same stop, you can pin your regular commute (line, direction, stop, and target time window) for one-tap tracking, receive **PWA Web Push alerts**, and manage commutes via a **RubyLLM** natural-language assistant.

---

## ✨ Features

- **Pinned Commutes (`CommuteWatch`):** Pin a route, direction, stop, days of week, and target time window (e.g., *"Going to College — 07:30 Weekdays"*) directly from any ETA screen and access them in one tap from the home screen.
- **Route Discovery:** Live-filtered bus line search powered by Turbo Frames and Stimulus.
- **Direction & Stop Timeline:** Clean drill-down from route → direction → ordered stop timeline with bookmarkable, reloadable URLs.
- **Live ETA Engine:** Timezone-aware arrival countdowns merging scheduled stop times (with per-trip fallback for in-progress buses) and live delays (`LIVE`, `READY`, `PREPREADY`), auto-refreshing every 30 seconds via Hotwire.
- **JSON Endpoints:** Structured JSON on `/routes.json`, `/routes/list`, `/routes/:route_id.json`, `/stops/:shape_id`, `/eta/:route_id/:shape_id/:stop_id.json`, and `/commute_watches.json`.
- **Proactive Web Push Alerts:** Installable PWA (`manifest.json` + `service-worker.js`) with VAPID Web Push subscriptions (`web-push`) and a Solid Queue recurring job (`CheckCommuteWatchesJob`) that alerts you when your pinned bus approaches or its delay shifts by 3+ minutes.
- **Natural-Language AI Assistant (`/assistant`):** Powered by [RubyLLM](https://rubyllm.com/) with 8 transit tools (`SearchRoutesTool`, `GetRouteDirectionsTool`, `GetShapeStopsTool`, `GetStopEtasTool`, `ListCommuteWatchesTool`, `PinCommuteWatchTool`, `UpdateCommuteWatchTool`, `DeleteCommuteWatchTool`) so you can check live buses or pin, pause, edit, and remove commutes in natural language.

---

## 🛠️ Tech Stack

| Layer | Technology |
|---|---|
| **Framework** | Ruby on Rails 8.1 (Ruby 3.4) |
| **Frontend** | Hotwire (Turbo + Stimulus) + Propshaft + Importmap |
| **Upstream Client** | Faraday + Ferrum (headless Chromium cookie refresh) |
| **Database / Jobs / Cache** | SQLite3 + Solid Cache / Solid Queue / Solid Cable |
| **Notifications *(Phase 2)*** | PWA Web Push (Service Worker + VAPID) |
| **AI Layer *(Phase 3)*** | RubyLLM (`RubyLLM::Tool`) |

---

## 🏗️ Project Structure

```text
app/
├── controllers/
│   ├── routes_controller.rb             # Home (pinned commutes + route search), JSON, directions
│   ├── shapes_controller.rb             # Ordered stops timeline & JSON
│   ├── etas_controller.rb               # Live ETA view (Turbo Frame) + Pin action & JSON
│   ├── commute_watches_controller.rb    # CRUD, pause/resume & live cards for pinned commutes
│   ├── push_subscriptions_controller.rb # PWA Web Push subscribe, unsubscribe & test notification
│   ├── assistant_controller.rb          # RubyLLM chat UI & Turbo Stream responses
│   ├── sessions_controller.rb           # User sign-in / sign-out
│   └── registrations_controller.rb      # User sign-up
├── jobs/
│   └── check_commute_watches_job.rb     # Solid Queue recurring alert monitor
├── models/
│   ├── user.rb / session.rb             # Authentication models
│   ├── commute_watch.rb                 # Pinned bus/stop/time-window model & pass matching
│   ├── push_subscription.rb             # Stored PWA Web Push browser subscriptions
│   └── assistant_message.rb             # Persisted AI chat history
├── services/onibus_pulse/
│   ├── client.rb                        # Faraday HTTP client + Ferrum cookie refresh
│   ├── eta_calculator.rb                # Clock-injectable, timezone-aware ETA engine
│   ├── transit_service.rb               # Cached domain facade (shared by UI, jobs, RubyLLM)
│   ├── web_push_notifier.rb             # VAPID Web Push delivery & expired cleanup
│   ├── assistant.rb                     # RubyLLM natural-language assistant facade
│   └── tools/                           # 8 RubyLLM::Tool classes
└── javascript/controllers/              # Stimulus controllers (search, ETA polling, Web Push)
```

---

## ▶️ Quick Start

### 🐳 Using Docker (Recommended)

```bash
docker compose up --build
```

- **App:** [http://localhost:3000](http://localhost:3000) (or `PORT=3001 docker compose up` if port 3000 is busy)

### 🔔 Enabling Web Push Notifications

Generate a VAPID keypair and export it in your environment (or `.env`):

```bash
docker compose run --rm web bin/rails web_push:generate_keys
```

Set `VAPID_PUBLIC_KEY`, `VAPID_PRIVATE_KEY`, and `VAPID_SUBJECT`, restart `docker compose up`, then tap **Enable** in the Proactive Bus Alerts banner on the home screen.

### 💬 Enabling the AI Transit Assistant

Set any supported provider key in your environment (or `.env`) and optionally `LLM_MODEL`:

```bash
export GEMINI_API_KEY=your-key   # or OPENAI_API_KEY / ANTHROPIC_API_KEY
```

Restart `docker compose up` and click **Ask AI** in the header (or visit `/assistant`).

### 📱 Testing PWA & Web Push on a Real Phone (No Deploy Needed)

Run Docker Compose with the optional Cloudflare Quick Tunnel profile to get an instant `https://*.trycloudflare.com` URL pointing to your local container:

```bash
docker compose --profile tunnel up --build
```

### 🏭 Local Production Docker Smoke Test

Build and run the `production` target locally (Thruster + Solid Queue + Solid Cache + Solid Cable + persistent SQLite volume):

```bash
docker compose -f docker-compose.prod.yml up --build
```

### 🧪 Running Checks & Tests

```bash
docker compose -f docker-compose.test.yml up --build --abort-on-container-exit --exit-code-from test test
```

This runs **RuboCop**, **Brakeman**, and the **Minitest** suite (`bin/rails db:test:prepare test`).
