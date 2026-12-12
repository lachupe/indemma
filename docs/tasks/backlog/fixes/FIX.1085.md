---
id: "FIX.1085"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "3067ef0c5bc4 2026-12-11"
stage: "shots"
branch: "fix/instance-cache-nodes"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1085 — instance_cache_smoke red: node count not level (side tiles still building at the baseline) and a stale keep_in lambda
## Goal and scope

tests/instance_cache_smoke.gd (serial map tier) was red on main a75a481c4b (and 8b33bca5bd on the edit machine):
"the node count comes back every round: 27311 ([27311, 28398, 28640, ...])" and twice "Lambda capture at index 0
was freed" from GroundItemsView.set_anchor(). Owned paths: src/runtime/world/side_draw.gd (building()),
src/runtime/world/map_window.gd (hooks_building()), tools/lib/headless_world.gd (busy()),
src/runtime/app/navigator.gd (take_room(): keep_in), tests/instance_cache_smoke.gd (settle_scene()).

Fact and owner: none (a settle notion of the window's hooks and a stale callable, no map fact).

## Acceptance

- In and out of Bree ten times the node count is the baseline every round.
- No "Lambda capture ... was freed" in the smoke's log.

## Validation

tests/run_all.sh --no-cache --no-shared instance_cache_smoke: passed (345 s), counts [28640 x10]; then plain
tools/quick_gate.sh with GATE_JOBS=1.

## Decisions and evidence

- A node diff per round (instance ids, grouped by path) showed every added node under the window's SideDraw/Tile_*:
  +930 in round 0, +524 in round 1, then level. Since PERF.14 SideDraw poses tiles on workers, 6 asked at a time and
  2 taken up a frame; settle_scene() never waited for the window's hooks, and SideDraw.building() said false in the
  gap where tiles within reach waited to be asked. The baseline was counted with the gate's and Bree's tiles half
  built. Not a leak: a put-away frame's tiles stay until FrameCache.released, by design.
- navigator.take_room() gave GroundItemsView.keep_in a lambda holding the MapRoomView of that moment; with the
  frames dropped (the discovery case) the view was freed and room_dressed() -> place_people() -> keep_off() called it.
- Notes: storage/hunt/instance-cache-1211.md.

## Handoff / resume

Updated: 2026-12-11 CET
Commit: branch fix/instance-cache-nodes
Implemented: MapWindow.hooks_building() is the one test of "a hook still builds" (HeadlessWorld.busy() and the smoke
call it); SideDraw.building() is also true while tiles within reach of the drawn frame wait to be asked; keep_in looks
the room's view up when called.
Validation: instance_cache_smoke passed alone; the gate on the branch head.
Next action: land.
Blockers / unverified: the exit report's 1 RID / 16 resources is unchanged and within tests/leaks.txt.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (3067ef0c5b 2026-12-11 instance_cache_smoke: settle waits for the window's hooks; the heap's ); not re-verified by picture.
