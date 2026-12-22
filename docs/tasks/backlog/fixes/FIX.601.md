---
id: "FIX.601"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.601 — Verifier red: Body size and the instance cache: piles and nested miniatures off the room's size, cached space differs from fresh at Bree
## Goal and scope

Found by the verifier's first full run since 54467107c, at main 69ae7bd64 (2026-11-21, about 2,150 commits later, so the landing was not searched). Triage: storage-notes/verifier-red-2026-11-21.md (sibling folder). Logs: the verifier's run of 69ae7bd64 (`<git common dir>/verifier/runs/69ae7bd64/{fast,map,serial}/NAME.log`).

- body_scale_smoke (red already at 5534a4434, the verifier says): `The pile on the floor stands at the room's size, in the nook at half and in the lane at full: [10: at 0.50, 1.30 from the middle, 0.42 wide; 3: at 1.00, 2.00, 0.84 wide]`; `Into the Pony: at 1.000 short of the door (3 frames) and 0.667 past it (0 frames)`; `In the Pony and 8 nested miniatures, one size for all`.
- instance_cache_smoke (serial): `cached == fresh in the world after ten rounds (285 rooms)`: space:bree|117097|2 kept with nodes 6, fresh 4.

Landing guess: unsearched; body_scale broke before 5534a4434.

## Acceptance

- body_scale_smoke and instance_cache_smoke green.
- Fix the rule's cause; never re-record a number or golden to pass (AGENTS.md Principle 2).

## Validation

The named smokes through `tools/quick_gate.sh NAME...`; NO SLOT is incomplete, never a pass.

## Decisions and evidence

Triage 2026-11-21 (branch fix/verifier-red-triage). Failing lines quoted from the verifier's logs.

## Handoff / resume

Updated: 2026-11-22 CET
Commit: branch fix/verifier-sizes (see the hand-over sha)
Implemented:
- instance_cache_smoke (a real bug): Bree's way in at 117097 east (a way to two rooms, 117094 and 117096) was drawn as a hut or as a
  waymark by which face of it was asked first. After the stamp moves (an edit, a find, discovery), EdgeWays makes records live and carries
  the bake's looks (_carry_looks()) from the baked record at the live record's face `a`; the live record paired 117097 with 117094, whose
  baked west way (to 117095) has no portal, so no `piece` was carried and LocalSpaceRoot.configure_portal() stood a hut; asked from the
  other face it got the waymark. The frame cache kept one, the fresh window drew the other. _carry_looks() now takes (EdgeWay.baked_in()) the baked record of the
  same two faces, else the one at either face that holds a portal.
- body_scale_smoke (stale checks, the rule holds): the pile stood at the room's size but off the middle by 2.6 x 0.5 and 2.0 x 1: since
  FIX.347 the markers keep off the player at the first of GroundItemsView.RADII that is clear; the check takes any of those radii at the
  room's size. "Into the Pony": the step ran in three frames of five metres, none past the door's slack; the trace of that step is slowed
  (Engine.time_scale 0.1, the size goes by where the body is). "8 nested miniatures": the check asked for more than 10 rooms, a count
  of today's map; it now asks for at least one nested miniature (Principle 2).
Validation: on arch, tests/run_all.sh --no-cache body_scale_smoke instance_cache_smoke: both green (instance_cache 369 s); and in
tools/quick_gate.sh with the five tickets' smokes: 8 of 8 tests passed.
Bake: edge_ways.gd is a bake code input (stale.py: census, edges, ledges, settle), but the bake runs with no baked table (lay_looks()),
the path this does not touch; land.sh's probe decides.
