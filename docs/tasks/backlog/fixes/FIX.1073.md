---
id: "FIX.1073"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1073 — Arrow ways up have no reach, but the ceiling and the hatch read it for every way up
## Goal and scope

Found 2026-12-11 by the FIX.1072 worker. An arrow end (facing_way "arrow": the way is drawn by the room across, here
only an arrow) carries no reach by design (WayHeights.drawn()). Two readers ask every way up for its reach:
src/runtime/rooms/room_ceiling.gd (the stairwell hole: `WayShape.top_of(view.anchors["exit:up"], "up")`) and
WayShape.hatch() (`reach_of(anchor, "up")`). WayShape.reach_of() reads anchor["reach"] and stops with a SCRIPT ERROR
where it is missing. Main's bake has 7 arrow ways up.

Owned paths: src/shared/map/way_shape.gd, src/runtime/rooms/room_ceiling.gd, the callers of top_of/reach_of/hatch.

Fact and owner: a way end's reach: way.vertical (bake/steps/bake_ways.gd); its readers' contract is WayShape.

## Acceptance

- No reader asks an arrow end for its reach: the readers that cut a stairwell or place a hatch take only drawn ends, through one
  WayShape predicate, and an arrow end cuts no hole in this room's ceiling.
- A rule test over the ways file (or made-up rooms with an arrow way up) builds the ceiling and the hatch with no SCRIPT ERROR.

## Validation

The rule test; a room with an arrow way up (from the ways file) built headless; quick_gate.

## Decisions and evidence

- tests/test_way_records_contract.py StoredEnds (FIX.1072) checks drawn ends carry reach; arrow ends carry none by design.

## Handoff / resume

Updated: 2026-12-11 CET (Bug Fixes)
Commit: none (ticket only)
Implemented: nothing.
Next action: give the readers one drawn-end predicate.
Blockers / unverified: none.
