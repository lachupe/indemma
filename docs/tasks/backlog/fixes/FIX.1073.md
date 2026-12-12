---
id: "FIX.1073"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "019b4bb1f88d 2026-12-11"
stage: "shots"
branch: "fix/1073-codex"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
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

Updated 2026-12-11 CET on `fix/1073-codex`.

The fix is in the working tree. Git could not lock the read-only worktree index.

`WayShape.drawn_room_end()` matches the bake's `WayHeights.drawn()` rule. The ceiling, hatch placement, room way builder,
movement boxes and far-way targets use it before reading room reach. Arrow ends keep their map marker and leave the
ceiling intact. The capture tool finds local stair frames through the view, and the overlay editor still finds the
arrow's scene node by its well name. Planar footprints still serve approach clearance and diagnostics.

`tests/arrow_way_smoke.gd` builds synthetic rooms with an arrow up and a drawn trapdoor up. It checks the ceiling and hatch
for both cases and fails on script errors. The 14 Python way-record contract tests passed, and GDScript lint found no new
failures.

The user will run the headless smoke and gate.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (019b4bb1f8 2026-12-11 Ways: one drawn-end predicate; an arrow way up cuts no ceiling hole an); not re-verified by picture.
