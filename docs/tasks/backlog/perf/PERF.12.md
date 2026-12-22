---
id: "PERF.12"
kind: "perf"
status: "superseded"
priority: "P2"
area: "perf"
renamed_from: ["FEAT.340"]
owner: "unassigned"
closed: "2026-11-21"
---

# PERF.12 — a cheap stand-in kit, always loaded at warm-up, dummy figures for the main races and mobs
Depends on: PERF.1 (the load test tour)
## Goal and scope

A small set of cheap models (a tree, a bush, a rock, a wall, a house, a figure per main race and mob shape) loaded at warm-up and kept, drawn while the real model loads.

## Acceptance

- The stand-in kit is in memory after the start; the never-wait ticket uses it.
- Its memory and the start's time in the results table.

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

Pairs with the never-wait ticket.
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.

Superseded by PERF.3 (the user, 2026-11-21: the stand-in kit is the never-wait ticket's own idea).

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)
