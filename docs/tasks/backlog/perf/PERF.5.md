---
id: "PERF.5"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: ["FEAT.333"]
owner: "unassigned"
---

# PERF.5 — shadow distance: which things cast shadows, how far
Depends on: PERF.1 (the load test tour)
## Goal and scope

Shadows have settings already (Graphics: shadows on/off, tree shadows off/near/all; presets laptop off/off, balanced on/near, full on/all). Measure what the directional shadow passes cost per view, and set a shadow distance and which kinds cast (trees only near; small props never).

## Acceptance

- The cost of the shadow passes per tour view is in the results table.
- A shadow distance and caster list chosen by the numbers; arch's Fangorn and Mirkwood views gain.

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

arch runs "full" (tree shadows all): ~20 fps in Fangorn and Mirkwood (the user, 2026-11-21). The laptop preset has shadows off.
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)
