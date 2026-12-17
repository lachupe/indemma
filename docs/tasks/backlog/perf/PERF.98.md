---
id: "PERF.98"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "ef6a52ec7bab 2026-12-16"
stage: "shots"
branch: "records/landed-trailers-1216"
stage_note: "landed 2026-12-16; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply"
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

## Miniature model read order, 2026-12-15

The user reported that the walls appeared about a minute after entering Bree on the laptop, while
writing a ticket beside the Prancing Pony. The report concerns the timing of the walls. The layout and
duplicate wall lines belong to FIX.1172 and ADR 0382. The inn will use its actual rooms at town scale.
This follow-up covers the general case of miniatures that still have an exterior model.

LocalSpaceRoot.model_files skipped every miniature even though build_shell reads its model. A cold
space was marked ready while the file was still unrequested. Collect the installed exterior when the
same shell rule applies. Spaces without an exterior and generated structures need no extra file.
Count waiting spaces when the room ladder asks for its turn, including when no room or prop remains.

The regression test failed four checks before the change and passed 27 checks after it. A headless
probe on the current world (storage/perf/ppi-1215/ppi-d.log) confirmed the cold model was required,
requested before placement and used without a placeholder on first construction. The probe explicitly
waited for delivery. It does not time the laptop delay. The separate side tiles contained 17 kit edges
touching the five rooms, only two marked interior-only. Shared that fixture with the layout owner.

### Closed 2026-12-16
The user, 2026-12-16: "Close all perf tickets, no images really possible." Landed and waiting for verification; closed on that word.

## Loading topic 2026-12-16

Unchanged by the Loading topic (ADR 0404, `docs/plan/loading-track.md`): houses first orders building, while PERF.127
removes the waits for the files. Houses and landmarks are few placements each and stay in this order.
