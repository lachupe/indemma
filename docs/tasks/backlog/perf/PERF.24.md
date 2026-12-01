---
id: "PERF.24"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.24 — dynamic resolution: the render scale follows the frame time (a switch)
Depends on: PERF.1 (the load test tour)
## Goal and scope

The render scale is fixed (the laptop preset 0.67). It drops by itself when frames run long and rises again when
there is room, between a floor and the setting. A Graphics switch, off by default until measured.

## Acceptance

- The tour's frame times with the switch on and off; no visible pumping in still views.

## Validation

The load test tour (PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

The user, 2026-11-21: "Could do, as togglable feature too."
Filed 2026-11-21 from what large engines do that the first PERF list missed.

## Later (the user, 2026-11-21)
Moved to the pre-release stage.

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)
