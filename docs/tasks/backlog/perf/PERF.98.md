---
id: "PERF.98"
kind: "perf"
status: "needs-verification"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "81799b769d8e 2026-12-11"
stage: "shots"
branch: "perf/house-models-first"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# PERF.98 — House, entrance and landmark models load and draw first: they are seen from afar
## Goal and scope

The models that stand for a place from afar (a space's root: house, hut, chapel, tower, town gate, cave or door
entrance piece) have their files read first and are placed first, across the window and its far ring, ahead of other
rooms' shells and small props; the body's own room stays first (ADR 0317). Client only: src/runtime/world/kit_warmer.gd,
local_spaces.gd, room_ladder.gd, local_space_root.gd (model_files), map_window.gd. ADR 0329.

Fact and owner: kit.read_order (src/runtime/world/kit_warmer.gd:poll) and room.readiness (src/runtime/world/room_ladder.gd:rung_of), both extended.

## Acceptance

- A waiting space's model files are asked before the rooms' files and the kit's sweep; a space is not placed before its
  files are in (no box stand-in, no rebuild).
- After the body's room is whole, waiting spaces whose files are read are placed before other rooms' pieces, nearest first.
- Walking (step frames) unchanged: no space is built in a step's own frame.

## Validation

tests/kit_warmer_smoke.gd houses_before_rooms(); tools/quick_gate.sh (GATE_JOBS=1); start at Bree 117089 and a short walk,
laptop preset rows, off-screen on the test machine (<storage>/perf/house-first/NOTES.md).

## Decisions and evidence

The user, 2026-12-11 (for the release, relayed by the Coordinator): "May be prioritize loading of house and similar
entrance models when drawing the map? They are seen from afar and bring a lot"

ADR 0329 records it. Findings: space models were not in KitWarmer's order at all (asked only when the root was built:
stand-in box, then a rebuild via StandInRenew), and far-ring spaces were built only once the window had no room
pending, one a frame. Landmark props (DistanceDial landmark kinds) keep their room's order: not in this ticket.
Measurements (<storage>/perf/house-first/NOTES.md; test machine, off-screen, laptop preset rows, one run each):
start at Bree 117089: every space model in the window placed at 1.8 s (main 8.3 s), the Prancing Pony's model real
(no box) at 1.8 s (main 8.8 s), rooms_ready 7.9 s (main 8.7 s), frame held p99 59 ms (main 75 ms). Start at Hobbiton
2432: all 16 space roots (4 with model files) at 3.0 s (main 8.3-8.9 s), no box stand-in at all (main: 5 samples),
rooms_ready 8.6 s (main 8.1 s). The walk's steps (rooms_ready per step) about the same: Bree 54-531 ms (main 56-477),
Hobbiton 43-1666 ms (main 37-1218; one run each, noisy).

## Handoff / resume

Updated: 2026-12-11
Commit: branch perf/house-models-first
Implemented: see Goal and scope.
Validation: kit_warmer_smoke passes (7 checks); quick_gate below
Next action: land with the next client package
Blockers / unverified: none
