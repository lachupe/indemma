---
id: "PERF.61"
kind: "perf"
status: "needs-verification"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "f7c7e674b028 2026-12-08"
stage: "shots"
branch: "claude/heuristic-tu-f45c9c"
stage_note: "landed 2026-12-08; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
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
Commit: branch claude/heuristic-tu-f45c9c (fdae64659 tour line, deec5c933 the change, 46fd57a1e conversions' tests)
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: `LandBake.changed_in(region)` with the pure `LandBakePlan.units_touched()` (margin `CHANGE_REACH` 32 units);
follow_near() passes `LandHeight.near_changed()` (the near weight's bands of the old and new window), update_mask_now()
the base's dirty cells of grounds, roads and offsets (full where the map, layout, level or ground floor changed or the
base was taken up whole); the room mask is announced when its mipmaps arrive (`GroundTakeup.mask_changed` ->
`WorldTerrain.mask_taken()`), not before; an in-flight tile is drawn again only if the region reaches it; the queue's
value says bare (nothing to show) or stale, bare first in the coverage order, stale finest first, nearest first
(`Plan.bare`). perf_tour prints a TOUR_LAND line a leg.
Validation: tests/land_bake_plan_smoke.gd (units within reach and none further, outside the square nothing, the slots'
seam, no rectangle all, in-flight tile, bare before stale, the conversions against WorldSurface.uv_of() and the shader's
cell arithmetic, a 2,048-unit level for the near strips); quick_gate.
Acceptance numbers (edit machine, integrated GPU, tour leg road_trollshaws_brolg, 62 rooms, preset full = Land detail
high and Fine ground on, one run each, machine loaded by other sessions): before (main + the tour line) changed=2,
132 tiles drawn, 398 passes; after changed=2 (1 local, 1 full), 230 units requeued, 97 tiles drawn, 290 passes, 0 stale
tiles drawn within the leg. Preset laptop (Fine ground off, so no near window; Discovery off in the tour): changed=0 over
the leg on main. The tour rarely fires changed(): the walk's cost was the fill, not requeues, on these legs.
Next action: coordinator review, then land after the release candidate.
Blockers / unverified: no tour leg discovers a room (Discovery mode off), so the mask path's region was not seen in play;
which of the after-run's two changes was the full one is not logged; the two runs had different machine load (tile
counts over a leg depend on frame rate). Not fixed, for tickets: `update_detail()` changes the detail mask, which the
bake's rooms loop reads (cell_built()), and never announces it.
