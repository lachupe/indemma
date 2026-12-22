---
id: "PERF.13"
kind: "perf"
status: "superseded"
priority: "P3"
area: "perf"
renamed_from: ["FEAT.341"]
owner: "unassigned"
closed: "2026-12-11"
---

# PERF.13 — per-zone model lists, loaded when the player nears the zone
Depends on: PERF.1 (the load test tour)
## Goal and scope

A list of the models each zone uses (Fangorn's trees, Bree's houses), built by the bake or a census; read ahead when the player approaches the zone, released when far.

## Acceptance

- The tour's move to a new place shows no kit.load in its first rooms.

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

Coarser and earlier than KitWarmer's rooms-ahead.
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)

## Superseded by PERF.36 (2026-12-11)

Folded into PERF.36 by its design (2026-12-10, section 5): the per-zone model lists are the room tiles header's model keys, which KitWarmer reads. Owner: the perf session.
