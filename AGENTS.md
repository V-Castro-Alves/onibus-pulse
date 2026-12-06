# Repository Guidelines

## Project Structure

- `app/services/onibus_pulse/` contains the domain services: `client.rb` (upstream HTTP + Ferrum headless Chromium cookie refresh), `eta_calculator.rb` (clock-injectable, timezone-aware ETA engine), and `transit_service.rb` (cached domain facade shared by controllers and future RubyLLM tools).
- `app/controllers/` defines the Rails controllers (`routes_controller.rb`, `shapes_controller.rb`, `etas_controller.rb`) serving both Hotwire HTML views and JSON endpoints.
- `app/views/` holds ERB templates and Turbo Frames; `app/javascript/controllers/` holds Stimulus controllers; `app/assets/stylesheets/application.css` holds application styles.
- `test/` contains Minitest unit and integration tests using WebMock to stub upstream HTTP calls.
- See `README.md` for the project overview and `design/` for PoC assumptions, validation criteria, and architecture review notes.

## Build, Test, and Development Commands

- From the repository root, run `docker compose up --build` to start the Rails 8 app on port 3000.
- From the repository root, run the full check and test suite in Docker:

  ```sh
  docker compose -f docker-compose.test.yml up --build --abort-on-container-exit --exit-code-from test test
  ```

  This runs RuboCop (`bin/rubocop`), Brakeman (`bin/brakeman --no-pager`), and Minitest (`bin/rails db:test:prepare test`).

## Coding Style and Naming

Follow Rails conventions and `rubocop-rails-omakase` (2-space indentation, `snake_case` methods/variables, `CamelCase` classes/modules). Keep business logic in `app/services/` rather than controllers so it can be reused by both Hotwire views and future `RubyLLM::Tool` classes.

## Testing Guidelines

- Use Minitest (`test/services/`, `test/controllers/`) and WebMock to stub upstream HTTP calls; never hit live `onibus.info` in automated tests.
- For ETA changes, test with a fixed clock and explicit transit timezone (`America/Sao_Paulo`), including midnight rollover and upstream failure cases.
- Run the Dockerized test suite before handing off changes and report any failed or skipped checks.

## Commits and Pull Requests

Prefer short, imperative commit subjects (for example, `feat: add RubyLLM route search tool`). Summarize changes, report checks run, and include screenshots for visible UI changes.
