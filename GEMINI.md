# Onibus Pulse

This repository contains the **Onibus Pulse** proactive real-time bus tracking application, built with **Ruby on Rails 8 + Hotwire** (Turbo & Stimulus), progressing toward **PWA Web Push notifications** (Phase 2) and a **RubyLLM** natural-language assistant layer (Phase 3).

## Architecture & Directory Layout

- **`app/models/`**
  - `commute_watch.rb`: Pinned bus/stop/time-window watches (`label`, `route_id`, `shape_id`, `stop_id`, `target_time`, `days_of_week`, `window_minutes`, `notify_before_minutes`, `active`) with `active_at?` and `matching_eta` time-window logic.
- **`app/services/onibus_pulse/`**
  - `client.rb`: Faraday HTTP client for `onibus.info` (including per-trip `/api/stoptimes/{trip_id}` lookups) with explicit timeouts and Ferrum (headless Chromium) cookie refresh on 401/403.
  - `eta_calculator.rb`: Timezone-aware, clock-injectable ETA calculation supporting `LIVE`, `READY`, and `PREPREADY` vehicles as well as standard and GTFS 24+ hour schedules.
  - `transit_service.rb`: Cached domain facade returning normalized routes, directions, stops, and typed `EtaResult` outcomes (`:ok`, `:empty`, `:not_found`, `:unavailable`).
- **`app/controllers/` & `app/views/`**
  - `RoutesController`: Home screen (Pinned Commutes + Turbo Frame route search), grouped/flat JSON, and route directions.
  - `ShapesController`: Ordered stop timeline and JSON stops endpoint.
  - `EtasController`: Live ETA screen with 30-second Turbo Frame polling (`eta_poll_controller.js`), "Pin this stop" action, and JSON output.
  - `CommuteWatchesController`: Create, edit, pause/resume, delete, and list (`JSON`) pinned commutes.
- **`test/`**
  - Minitest suite (`test/models/`, `test/services/`, `test/controllers/`) using WebMock to stub upstream HTTP calls.

## Running Locally & Testing

- **Start app:** `docker compose up --build` → `http://localhost:3000` (or `PORT=3001 docker compose up`)
- **Run RuboCop, Brakeman, and Minitest:**
  ```bash
  docker compose -f docker-compose.test.yml up --build --abort-on-container-exit --exit-code-from test test
  ```
