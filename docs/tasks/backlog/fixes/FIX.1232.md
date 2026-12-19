---
id: "FIX.1232"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Front stair at 14417 clears 14416 footing margin cleanly"}
topic_plan: "self"
fast_check: "Focused front-stair footing clearance test"
deep_check: "quick_gate --landing + bake"
implementers: ["agy-ca702afd"]
stage: "gate"
branch: "fix/1232-front-stair-footing-margin-1219@70f356abf1c31f03b4566bfc2268d49b2064a74c"
stage_note: "NEEDS BAKE (3l, 6e, 6w, 8, 8s); quick_gate --landing PASS, handover_check OK"
assignment: {"session": "agy-ca702afd", "machine": "archalpha", "started": "2026-12-19T12:09:24Z"}
---

# FIX.1232 — Room 14417: its front stair at a frame front stands within the footing margin of 14416's core
## Goal and scope

Request: split from FIX.977 (review 2026-12-17): room 14417 (city, a frame front) is the one room of FIX.977's 16 its rule cannot hold.
Outcome: 14417's front stair at its frame front stands on its room's plate, or the reason it cannot is decided. Today its stair stands
within the footing margin of the neighbouring room 14416's core, so the core cannot reach the stair (ADR 0424: never onto another room's
core) and the census names it "reaches another core". A layout / neighbour-core matter, not FIX.977's rule.
Depends on: FIX.977
Constraints: ADR 0287 (the stair at a face keeps its spot), ADR 0424 (the core reaches the stair, never onto another core); the game's
footing check (PlateRim.opening_on(), WayRules.fit_on_plate()) asks the margin on every side.

Fact and owner: plate.front_stair, owner bake/planes/planes_region.py:core_holding_stairs.

## Acceptance

- 14417's front stair is held: it is not in the planes report's `front_stairs_unheld` of a bake.
- 14416's plate still holds its own stairs; no stair at a face moves unless the user decides otherwise.

Capture rooms: 14417, 14416

## Validation

The census (bake/tools/stair_bounds_census.py) and `front_stairs_unheld` on a bake; pictures of 14417 and 14416 on the stair's side.

## Decisions and evidence

From FIX.977 (fix/977-face-rooms-1217): on the 2026-12-17 world the stair lies 0.2 past 14417's block plus the margin, and its reach
meets 14416's core. Choices for whoever takes it: the neighbour's core yields where the stair stands, the frame front's `at` is taken
elsewhere (the stair moves: needs the user), or the two rooms' layout gives the stair room.

## Handoff / resume

Updated: 2026-12-17
Commit: none
Implemented: nothing
Validation: none
Next action: read why the layout puts 14417's frame front within the margin of 14416's core
Blockers / unverified: no bake read for these two rooms

## Reconciled 2026-12-18 (Stabilize)

Not started: the user's stop on new tickets 2026-12-18 ("finish the tickets you work on and do not start any new"). Status open, no stage, owner unassigned.
