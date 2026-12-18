---
id: "FIX.1253"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1253 — A test keeps the hidden LET ME IN button hidden (ADR 0429)
## Goal and scope

Request: the review of perf/hide-let-me-in-1217 (2026-12-18, <storage>/reviews/hide-let-me-in-1217.md, note 3), filed at the Coordinator's word: no test guards that the LET ME IN button stays hidden. The user, 2026-12-17: "Disable the LET ME IN button, just hide it." (ADR 0429).
Outcome: a smoke builds the loading panel in each warm-up state (warming, offered, settled) and checks the button is never visible. Excluded: removing the let-in path (the user: "just hide it").
Depends on: PERF.132, ADR 0429 (branch perf/hide-let-me-in-1217).
Constraints: ADR 0429; tests guard rules, not wording.

Fact and owner: none.

## Acceptance

- A smoke fails if the loading panel ever shows the LET ME IN button.

## Validation

The new smoke in the gate; quick gate.

## Decisions and evidence

Filed 2026-12-18 by mume-59 from the review note.

## Handoff / resume

Updated: 2026-12-18
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: add the smoke; ADR 0429's hidden button is on main (0d0c5365d3).
Blockers / unverified: the hiding branch landed first.
