# Proof-of-concept validation plan

## 1. Establish a repeatable baseline

Run the backend Compose check and frontend lint and build commands from [Repository Guidelines](../AGENTS.md). Record versions and failures. Prepare synthetic fixtures for a route, its directions, the stop schedule, and live updates. Freeze the test clock. Smoke-test the deployed build on a phone and directly reload the ETA URL. Confirm the browser reaches the pilot API without relying on the viewer's localhost.

## 2. Stress the arrival contract

| Scenario | Expected result |
| --- | --- |
| Correct trip and stop with early, on-time, or delayed live update | ETA matches the service-day schedule plus delay. Upcoming arrivals are ordered and the current source and age are visible. |
| Midnight rollover, container in UTC, or after-midnight schedule notation if supported | Output stays correct in the agency timezone. Unsupported times produce an explicit data-quality outcome. |
| Same stop repeated on a loop, trip IDs that differ across feeds, or a mismatched route/shape/stop | The app uses the correct stop occurrence and trip or reports a clear unmatched result. |
| No service, an empty live response, malformed data, source unavailable, and stale data | Each condition follows the agreed contract. A failed refresh never advances the freshness timestamp. |
| Manual refresh during polling, slow response, navigation away, and reconnect | An older response cannot overwrite newer data or another stop's data. The app shows a recoverable state. |
| Multiple viewers on one route during a slow source response | The API fails within its configured budget and request counts stay within the approved upstream allowance. Exercise this with a fixture server. |

## 3. Run a small rider pilot

Suggested starting targets for discussion. Set thresholds and sampling rules before collecting data.

- **Usability:** Five riders perform a first-use and repeat lookup on a phone in both tools. Aim for at least four of five to complete the repeat task unassisted within 20 seconds and select the correct direction and stop. Report the baseline timing as well.
- **Coverage:** Observe at least 30 arrivals across two routes, both directions, and peak and off-peak periods. Aim for fresh, matched predictions on at least 80% of observed arrivals. Use every eligible observation as the denominator.
- **Accuracy:** Compare the last available prediction approximately five minutes before arrival with the observed time and the schedule-only estimate. Aim for median absolute error at most two minutes, with a lower median than the schedule-only baseline. Report 90th-percentile absolute error, late predictions that could cause a missed bus, missing predictions, and actual lead times. Treat results as directional given the sample size.
- **Reliability:** Agree a freshness budget based on provider cadence. Every scripted stale or unavailable case must display the correct state. Run a 30-minute synthetic load test at the agreed pilot concurrency and record request counts and tail latency.

## Record and decide

For each run, capture build revision, environment, route/shape/stop, service date and timezone, source observation timestamp if available, fetch time, prediction, observed arrival, failure category, and result. Keep rider notes anonymous. Review accuracy and availability together so missing predictions remain visible.

Proceed with a small live pilot after confirming source access, deployment, and correct failure states. Expand only if usability, coverage, and accuracy support the rider decision. If a target fails, narrow scope or revise the workflow and repeat the affected measurement. No pilot runs or baseline measurements were performed during this review.
