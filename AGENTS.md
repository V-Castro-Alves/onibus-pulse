# Repository Guidelines

## Project Structure

- `app/services/onibus_pulse/` contains the domain services: `client.rb` (upstream HTTP + per-trip schedule fallback + Ferrum headless Chromium cookie refresh), `eta_calculator.rb` (clock-injectable, timezone-aware ETA engine supporting `LIVE`/`READY`/`PREPREADY`), and `transit_service.rb` (cached domain facade shared by controllers, Solid Queue jobs, and future RubyLLM tools).
- `app/models/commute_watch.rb` models pinned commutes (route, direction, stop, target time, weekday schedule, watch window, and pass-matching logic for proactive alerts).
- `app/controllers/` defines the Rails controllers (`routes_controller.rb`, `shapes_controller.rb`, `etas_controller.rb`, `commute_watches_controller.rb`) serving both Hotwire HTML views and JSON endpoints.
- `app/views/` holds ERB templates and Turbo Frames; `app/javascript/controllers/` holds Stimulus controllers; `app/assets/stylesheets/application.css` holds application styles.
- `test/` contains Minitest unit and integration tests using WebMock to stub upstream HTTP calls.
- See `README.md` for the project overview, `ROADMAP.md` for the phased roadmap (Phase 1: Pinned Commutes, Phase 2: PWA Web Push + Solid Queue, Phase 3: RubyLLM), and `design/` for PoC assumptions and architecture review notes.

## Build, Test, and Development Commands

- From the repository root, run `docker compose up --build` to start the Rails 8 app on port 3000 (override with `PORT=3001 docker compose up`).
- From the repository root, run the full check and test suite in Docker:

  ```sh
  docker compose -f docker-compose.test.yml up --build --abort-on-container-exit --exit-code-from test test
  ```

  This runs RuboCop (`bin/rubocop`), Brakeman (`bin/brakeman --no-pager`), and Minitest (`bin/rails db:test:prepare test`).

## Coding Style and Naming

Follow Rails conventions and `rubocop-rails-omakase` (2-space indentation, `snake_case` methods/variables, `CamelCase` classes/modules). Keep business logic in `app/services/` and `app/models/` rather than controllers so it can be reused by Hotwire views, Solid Queue background jobs, and future `RubyLLM::Tool` classes.

## Testing Guidelines

- Use Minitest (`test/models/`, `test/services/`, `test/controllers/`) and WebMock to stub upstream HTTP calls; never hit live `onibus.info` in automated tests.
- For ETA and `CommuteWatch` time-window changes, test with a fixed clock and explicit transit timezone (`America/Sao_Paulo`), including midnight rollover, `READY`/`PREPREADY` clamping, and upstream failure cases.
- Run the Dockerized test suite before handing off changes and report any failed or skipped checks.

## Commits and Pull Requests

Prefer short, imperative commit subjects (for example, `feat: add PWA Web Push subscriptions`). Summarize changes, report checks run, and include screenshots for visible UI changes.
