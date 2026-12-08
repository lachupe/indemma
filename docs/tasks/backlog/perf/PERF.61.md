---
id: "PERF.61"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Bake reshaping"
---

# PERF.61 — A local change of the land requeues its own chunks
## Goal and scope

`LandBake.changed()` (`src/runtime/world/land_bake.gd:254`) queues again every chunk of every level the bake holds: 48, 108 or
192 chunks by Land detail, one drawn a frame, 589,824 producer pixels a chunk over the three passes. It is called through
`WorldTerrain.land_changed()` from five places; two of them are local changes that happen while walking: `follow_near()`
(the near height window re-centres) and `update_mask_now()` (the room mask changes). A walk therefore redraws the whole
land for a change of one strip or one room.

Change: those two callers pass the rectangle that changed; only the chunks that overlap that rectangle widened by a margin of
two cells are queued (the margin is the widest reach of a read: one cell for the rooms' corner blend plus the class wander's
9.5 units). The three global callers (`configure()`, `show_settled()`, `show_country()`) keep the full requeue. The choice of
chunks is a pure function, so a rule test can hold it.

Source: the land study, `<storage>/bake-model/switch/LANDBAKE-STUDY.md` sections 2.5 and 5.4 (slice 4 of its section 5.3);
part of PERF.15's refinement of 2026-12-08.

Depends on: FIX.996's bounded patch draw landing first (the same file, `land_bake.gd`).

Fact and owner: none new (LandBake's own planning).

## Acceptance

- A rule test on the pure function: every chunk that touches the rectangle and its margin is queued, none further; a global
  change still queues every chunk.
- Chunks drawn over a tour leg are counted before and after (`LandBake.stats["changed"]` and the chunks drawn), and the
  numbers are written into this ticket; the land looks the same after a walk (no stale chunk beside the figure).

## Validation

The rule test of the planner function; `tools/quick_gate.sh`; the load test tour (PERF.1) on the test machine for the
chunks drawn before and after. NO SLOT is incomplete, never a pass.

## Decisions and evidence

- Filed 2026-12-08 from the land study (section 5.4's text), as piece 4 of its build plan (`LANDBAKE-BUILD-PLAN.md` beside it).
- How often `changed()` fires on a tour leg is not measured today; this ticket's acceptance measures it.
- Order: after FIX.996's bounded patch draw has landed, since both edit `land_bake.gd`.

## Handoff / resume

Updated: 2026-12-08
Commit: ticket only
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: wait for FIX.996, then build the pure function and its rule test
Blockers / unverified: FIX.996 landing first; the chunks drawn over a tour leg are not yet measured
