> Proposed replacement for the root AGENTS.md. Paths are relative to the repository root.

# Repository Guidelines

## Project Structure

- `onibus_pulse_backend/main.py` defines the FastAPI endpoints. `scraper.py` handles upstream bus data. Backend tests live in `onibus_pulse_backend/tests/`.
- `onibus_pulse_frontend/` contains the React, TypeScript, and Vite app. Route-level views live in `src/screens/` and reusable UI in `src/components/`. Put imported assets in `src/assets/` and static assets served directly in `public/`.
- See `README.md` for the project overview and API usage.

## Build, Test, and Development Commands

- From the repository root, run `docker compose up --build` to build and start both services. The frontend uses port 80 and the API uses port 8000.
- From the repository root, run the same backend checks as GitHub Actions:

  ```sh
  docker compose -f docker-compose.yml -f docker-compose.test.yml up --build --abort-on-container-exit --exit-code-from test test
  ```

  This runs Ruff lint and format checks, Bandit, pip-audit, and pytest.
- From `onibus_pulse_frontend/`, run `npm ci` to install locked dependencies, `npm run dev` to start Vite, `npm run lint` to run ESLint, and `npm run build` to type-check and build production assets.

## Coding Style and Naming

Use four spaces and `snake_case` for Python functions and variables. Follow Ruff formatting. Use two spaces in TypeScript and JSX, PascalCase for component names and their files (for example, `RouteCard.tsx`), and camelCase for props and local variables. Keep component styles in the matching CSS file.

## Testing Guidelines

Name backend test modules `test_*.py` and test functions `test_*`. Use FastAPI's `TestClient` for endpoint tests and mock the scraper to avoid live upstream calls. Add regression coverage when fixing backend behavior. No coverage threshold or frontend test runner is configured. Exercise affected frontend flows locally.

## Commits and Pull Requests

Prefer short, imperative commit subjects. Recent history uses prefixes such as `feat:` and `docs:` alongside plain imperative subjects. In the pull request, summarize the change and report checks run, including any failures or skipped checks. Link a related issue when available and include screenshots for visible UI changes.

## Arrival Data and Definition of Done

- See `design/concept.md`, `design/poc-validation.md`, and `design/architecture-review.md` for pilot assumptions, acceptance scenarios, and proposed architecture changes.
- Use synthetic fixtures for automated checks. Use approved data sources and observe their request limits for live checks. Keep session data out of logs and committed files.
- For ETA changes, test with a fixed clock and the agency service timezone. Assert the result and its data state. Include a relevant service-day boundary or upstream failure case when the change affects it.
- Before handing off a backend change, run the Compose checks. For frontend changes, run lint and build. For serving or navigation changes, reload a nested route in the deployed build. Report any failed or skipped check and why.
