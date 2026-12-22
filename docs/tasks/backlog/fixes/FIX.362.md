---
id: "FIX.362"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.362 — Hollows beside water fill to the water surface, not its bed (pits)
## Goal and scope

The pits pass (`bake/pits.py` `fill()`, run in `planes_faces_stage.join_tiles()`) fills a closed hollow among the rooms to its
spill, but a hollow that touches water spills into it at the water's bed (the wet points are outlets), so a dip beside water can stay
under the water's surface: an R1 fault (`bake/water_verdict.py` bank_faults: dry land within BANK_REACH under the sheet). Rule
to make: water counts as an outlet at its surface (the sheet, `water_verdict.sheet_grid()`), not its bed, so such a hollow fills to the
water beside it. Owned paths: `bake/pits.py`, its call in `tools/planes_faces_stage.py`.

## Acceptance

- No dry hollow beside water stands under that water's surface after the pits pass (R1 down; the ratchet lowered to the new count).
- Rooms' plates still read their floors at their centres (R9), doors and chasm beds untouched.

## Validation

Rule test on a synthetic grid (a hollow beside a pond fills to the pond's sheet, one away from water to its spill); one trial bake,
`python3 bake/water_verdict.py census`, the map tier; `tools/quick_gate.sh --auto`.

## Decisions and evidence

- Found by FEAT.137 P3 (branch feat/feat137-p3-falls, trial `~/mume/storage/p3-falls/trial8`): one R1 point at (267.8, -175.1), a
  dip in 12158 Path to a Stream about 0.4 under the floors round it (there on main too: 0.93 against 1.35/1.16/1.88), 0.29 under the
  Small Stream 12531/12532 (0.82) once the Glanduin let-down (12152 down 1.9) took 12392 Grassy Plain from 1.16 to 0.57 by the walk limit.
- Second case (arch A18, 2026-11-03): the sea-level hollow east of the Lhun mouth, R1 17 points on main: dry land under the sea's
  surface beside it; the same rule (water an outlet at its surface) fills it.
- From BAKE.5's wrap-up (FEAT.133, closed 2026-11-03): one R1 point of low ground beside the last stretch of RV.1, east
  of Trail at a Cave 8437, about 2.75 under the lowered water; the bank pass does not raise it (cause not found).
- Also from BAKE.5: Misty Swamp 112393 over 112224 (5 R2 and 11 R1 points): the higher pool's west rim stands over the lower
  room's land. Not a hollow: it needs a rim-inset rule (the upper pool's rim kept inside its own room); take it with this
  fix or split it out.
- The change moves land map-wide (every hollow beside water): its own trial and movers list, not a hand fix of the one point.
- The user, 2026-11-03 ("Accept and hand over"), accepted the falls with R1 one over main's ceiling; the ratchet file is not raised on the
  branch (any rise goes to the user first, against the ceilings of the release it lands on).

## Handoff / resume

Updated: 2026-11-03
Commit: none
Implemented: nothing yet
Validation: none
Next action: write the rule in pits.fill() and its test
Blockers / unverified: none

Capture rooms: 12158, 12531, 12532

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): main commit e7004536b: Close FEAT.133 (bake review): BAKE.5 and BAKE.10 done on main; leftove

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: unstaged 12-02; sweep names e7004536b (BAKE.5/BAKE.10) low confidence; pits fill rule not confirmed
