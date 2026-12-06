# Architecture and engineering foundation review

## Verdict

Keep the React/Vite frontend, FastAPI API, upstream adapter, and Compose deployment for the proof of concept. Their boundaries fit a single-region transit lookup app. The main changes are local to the current design, but source permission and ETA correctness are pilot gates. A different authorized data source may require replacing the adapter and revisiting identifier matching. Defer a database, background workers, and additional services until measured requirements justify them.

## Current system

```mermaid
flowchart LR
    Browser["React route, direction, stop, ETA views"]
    API["FastAPI endpoints and ETA calculation"]
    Adapter["OnibusScraper"]
    Source["onibus.info"]
    Browser -->|HTTP and 30-second ETA polling| API
    API --> Adapter
    Adapter --> Source
```

The repository implements route, direction, stop and arrival lookup. ETA joins live trip delay with scheduled arrival at the chosen stop. The UI polls every 30 seconds ([ETA screen](../onibus_pulse_frontend/src/screens/EtaScreen.tsx#L48)), while the README says five minutes. Nginx serves the production frontend and Compose exposes the API on a separate port ([frontend image](../onibus_pulse_frontend/Dockerfile), [Compose](../docker-compose.yml)). The inspected flow uses transit identifiers and vehicle prefixes. It has no account or rider-location workflow. Hosting, audience size, and operational ownership are unconfirmed.

## Findings and acceptance checks

| Priority | Criterion and evidence | Current enforcement | Proposed change and acceptance |
| --- | --- | --- | --- |
| Gate | **Source access.** The onibus.info adapter depends on browser-derived session state and retries authorization failures ([adapter](../onibus_pulse_backend/scraper.py#L25)). Rights, identifiers, and service guarantees are unknown. | No approved source recorded in the reviewed docs. | Document permission, usage limits and data semantics for an approved feed. Use fixtures until confirmed. Demonstrate route, schedule and live identifiers joining for the pilot routes. |
| High | **ETA correctness.** The API uses server-local time and a 12-hour rollover heuristic. The current ETA test asserts only that the result is a list ([calculation](../onibus_pulse_backend/main.py#L152), [test](../onibus_pulse_backend/tests/test_main.py#L107)). | API responses are modeled and endpoint tests use mocks. Accuracy and service-day behavior are unverified. | Extract a small clock-injected calculation in the backend. Use the agency service date and timezone. Assert exact outcomes around midnight, offsets, missing joins and past predictions with fixtures. |
| High | **Freshness and failure.** The API conflates absent live payloads and upstream failures. The frontend marks a successful fetch with browser time and suppresses automatic refresh errors ([endpoint](../onibus_pulse_backend/main.py#L125), [screen](../onibus_pulse_frontend/src/screens/EtaScreen.tsx#L22)). | Response models define fields. No explicit freshness/failure contract in the audited code. | Agree a compatible contract that distinguishes source observation, API fetch time, and unavailable timestamps. Verify that stale data stays labeled and no-results messaging requires a successful query. |
| High | **Real-device delivery.** Screens fetch browser localhost and FastAPI has no CORS middleware here. The Nginx image supplies no SPA fallback ([example fetch](../onibus_pulse_frontend/src/screens/HomeScreen.tsx#L17), [app](../onibus_pulse_backend/main.py#L7), [frontend image](../onibus_pulse_frontend/Dockerfile)). | Compose builds and exposes both images. Cross-origin requests and deep links were not smoke-tested. | Prefer same-origin API forwarding and an SPA fallback. Verify route lookup and deep-link reload from a phone using the pilot hostname. |
| High | **Reliability and load.** Requests lack timeouts, ETA calls fetch two upstream resources, and the app shares mutable adapter state across requests ([adapter](../onibus_pulse_backend/scraper.py#L70), [ETA endpoint](../onibus_pulse_backend/main.py#L125)). | No request budget or concurrency checks observed. | Bound requests and concurrent work. Measure upstream requests per route and shape at pilot load. Cache schedule data by shape and coalesce live fetches by route only where the source permits it and the freshness budget supports it. Test slow and failed responses against fixtures. |
| Medium | **Verification and reproducibility.** Backend CI runs Ruff, Bandit, pip-audit and pytest. The frontend has ESLint, strict TypeScript and a lockfile, while its image uses npm install ([workflow](../.github/workflows/backend-tests.yml), [frontend scripts](../onibus_pulse_frontend/package.json), [image](../onibus_pulse_frontend/Dockerfile)). | Checks are configured for backend changes. No frontend workflow was found. | Use npm ci in the image and add frontend lint and build to CI before shared deployment. Add deterministic ETA regression coverage and one browser smoke check. |

## Implementation order

1. **Confirm the source and rider pilot.** Agree the target routes, source authorization, refresh limits, timezone, and identifier semantics. This gates live evaluation. Synthetic fixtures can support the next two steps in parallel.
2. **Make the fixtures exercise the full flow.** Fix serving and deep links. Introduce a small typed provider boundary for outcomes and timestamps and isolate the ETA calculation behind the existing FastAPI entry points. Preserve existing response behavior until a contract change is agreed. Run the Compose backend checks and frontend lint and build. Apply the [PoC acceptance cases](poc-validation.md).
3. **Set operational limits before shared access.** Bound latency and upstream traffic. Record source latency, outcome, freshness where known, and unmatched trips. Keep credentials and raw session data out of logs and fixtures. Load-test with a fixture server before a live pilot.
4. **Use measurements to choose the next design change.** An in-process cache is a candidate for one API instance if repeated reads dominate. Consider scheduled ingestion or a shared cache once multiple instances need the same snapshot or request-driven fetching cannot meet latency and upstream limits. Revisit persistence when an accepted feature requires durable state.

This is a repository-backed static review. Docker and npm were unavailable in the review environment. Builds, tests, browser behavior, upstream access, load, and ETA accuracy remain unverified. No production deployment, external data requests, or code changes were made.
