# Onibus Pulse

This repository contains the **Onibus Pulse** real-time bus tracking application, built with **Ruby on Rails 8 + Hotwire** (Turbo & Stimulus) and prepared for a **RubyLLM** natural-language assistant layer.

## Architecture & Directory Layout

- **`app/services/onibus_pulse/`**
  - `client.rb`: Faraday HTTP client for `onibus.info` with explicit timeouts and Ferrum (headless Chromium) cookie refresh on 401/403.
  - `eta_calculator.rb`: Timezone-aware, clock-injectable ETA calculation supporting standard and GTFS 24+ hour schedules.
  - `transit_service.rb`: Cached domain facade returning normalized routes, directions, stops, and typed `EtaResult` outcomes (`:ok`, `:empty`, `:not_found`, `:unavailable`).
- **`app/controllers/` & `app/views/`**
  - `RoutesController`: Home route search (Turbo Frame), grouped/flat JSON, and route directions.
  - `ShapesController`: Ordered stop timeline and JSON stops endpoint.
  - `EtasController`: Live ETA screen with 30-second Turbo Frame polling (`eta_poll_controller.js`) and JSON output.
- **`test/`**
  - Minitest suite using WebMock to stub upstream HTTP calls.

## Running Locally & Testing

- **Start app:** `docker compose up --build` → `http://localhost:3000`
- **Run RuboCop, Brakeman, and Minitest:**
  ```bash
  docker compose -f docker-compose.test.yml up --build --abort-on-container-exit --exit-code-from test test
  ```
