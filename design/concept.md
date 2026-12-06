# Onibus Pulse concept brief

## Rider and decision

Start with riders who repeatedly take the same route from the same stop. Test whether they can answer “When should I head to the stop?” quickly enough to act on the answer. Treat the target service area, pilot routes, and rider segment as hypotheses until confirmed. The repository describes a bus tracker backed by onibus.info and lists favorites, maps, proximity, and alerts as proposed capabilities ([README](../README.md), [roadmap](../ROADMAP.md)).

The first product hypothesis is that a rider can select the correct direction and stop, understand the next arrival and its freshness, and return to that same view more easily than with their current method. If the pilot uses the same arrival source as the rider's existing tool, test speed and clarity as the potential benefits. Measure prediction accuracy independently.

## Proof-of-concept scope

- Choose one service area and two routes with both directions represented. Include a route with a branch or loop if the approved data supports it.
- Deliver route → direction → stop → next arrival on a phone. Make the stop view reloadable and let riders revisit it with a bookmark during the pilot.
- Show the data age and distinguish live, scheduled (if supported), stale, no arrivals confirmed, and unavailable. Show when freshness is unknown.
- Use fixtures to test navigation and failure states while source access is being resolved. Evaluate real-world coverage and accuracy with authorized data and independent observations.
- Defer maps, location permission, accounts, push alerts, and multi-route watch until the core task proves valuable. Prioritize local favorites only if repeat access is the measured friction.

## Assumptions to challenge

| Assumption | How to challenge it | Decision if it fails |
| --- | --- | --- |
| A dependable source is available for the pilot area. | Confirm authorized access, display terms, expected update cadence, request budget, and schedule/live identifiers with the source owner or published documentation. | Continue with fixtures or choose a region with a supported feed. |
| Riders can select the intended direction and stop. | Ask riders to find their actual stop unaided. Include similar headsigns, branches, and repeated stop names. | Revise route and stop labels and selection before expanding scope. |
| Live data supports a better decision. | Compare observed arrivals with predictions and schedule-only estimates at the same lead time. Record gaps and skipped trips. | Narrow coverage, label the product schedule-only where appropriate, or stop the live pilot. |
| The repeat workflow beats the rider's existing method. | Run the same timed task with both tools. Alternate order and record wrong choices and requests for help. | Identify a concrete workflow problem before adding features. |

## Open decisions

Confirm the service area and transit timezone, intended pilot audience, accepted source terms and limits, and the error and freshness riders can tolerate. No market demand, feed access, or accuracy has been established by this repository review. Record decisions and observed evidence in the [PoC plan](poc-validation.md).
