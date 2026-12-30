---
id: "FIX.976"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "fix/976-on-house-kit-1223@df28ea6eac"
worktree: "mume3d-fix976-hk"
stage_note: "House kit integrates it; lands with --remaining, acceptance line 1 is open"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-fix976-hk", "branch": "fix/976-on-house-kit-1223@df28ea6eac", "started": "2026-12-23T22:47:45Z"}
track: "House kit track"
---

# FIX.976 — Lay a world footprint's level into the land so the side measure sees it
## Goal and scope

FIX.971 (ADR 0286) gives every world footprint a level (heights.json `spaces` `level`) and decides which rooms meet it as one ground
(`meets`). The land under a footprint is still the land the bake solved without that level, so closed_sides measures a room's side
toward a footprint against land the footprint does not stand on. Where rule 3 (open rooms disagree) leaves an open room more than a
step off the level (planes_faces.json `footprint_levels.left_off`, 13 footprints on the 2026-12-07 map), the room keeps an open
letter yet does not meet the footprint, and the player sees a seam with no face between them.

Lay the footprint's level into the land (the fine stamp, before closed_sides) so the side measure sees the step and closes or opens
the side by the land's own rule.

Owned paths: bake/footprint_levels.py, the fine stamp stage, bake/closed_sides.py.

Fact and owner: space.ground_level, space.meets_ground (bake/footprint_levels.py)

Also in this ticket: hand room_planes' levels out of solve()'s result instead of the LEVELS global
(tools/room_planes.py:space_levels reads the global; footprint_levels.stage takes them from there).

## Acceptance

- `footprint_levels.left_off` is empty on the whole map: every open room beside a footprint stands within a step of its level, or
  its side toward the footprint is closed by closed_sides.
- room_planes' levels reach footprint_levels as a value of solve()'s result; no module global is read.

## Validation

tests/test_footprint_levels.py rule tests; tools/quick_gate.sh. The first acceptance line is proven by tests/test_footprint_levels_baked.py
(`left_off` is empty) in the package bake.

## Decisions and evidence

- Design question (the Bake reshaping coordinator, 2026-12-07): once the level is laid into the land, the level and the side letters
  become circular: the level changes the land the letter is measured on, and footprint_levels decides the level from the final
  letters ("the FINAL letter wins": a level is decided from what the finished stage says about the sides). The order is decided here,
  before any code.

Follow-up of FIX.971 review (Bake reshaping coordinator, 2026-12-07): the meets rule stays the bake's; the seam case is real until
the level is in the land.

## Handoff / resume

Updated: 2026-12-23. This section replaces the older one below.
Branch: fix/976-on-house-kit-1223 @ df28ea6eac, on House kit's base; House kit owns the integration, for the bake after the next one. It must
land with `--remaining`: this ticket stays open.
Built: the front room standing on the footprint's own cell gives its floor (14 footprints change level, at most +0.86); `left_off` reports every
rule except a miniature's, only across cells no storey-0 room stands on.
Dropped: the stamp of fix/976-level-once-1217, its seat rule and its order. A flat stamp with no blend makes a step at the cell edge wherever
level and land differ. ADR 0495 is revised; land_lay (MAPEDIT.1463) is the one lay.
Still open:
- Acceptance line 1 is not met: 88 footprints, 153 sides. At 108 of the 153 the land has no step at all, 18 have a walked exit. What the
  player should see there, and so what this line should say, is the user's decision.
- A hand height statement over a miniature's pinned level is not built (one such statement on the map, and it is met).
- land_lay lays most footprints at the mean of the rooms round them while the level is the front room's floor: 39 of 137 with flat free ground
  differ by more than 0.3, up to 2.55. Not proven in a solve.
Split off: FIX.1619 (the doors of one place), FIX.1620 (the hump east of 8746).
Checks on df28ea6eac: test_footprint_levels, test_footprint_levels_baked, test_front_ground_room, test_fact_owners, test_miniature_levels,
test_land_lay, test_closed_sides pass. No gate, no bake.

## Earlier handoff, 2026-12-18 (the dropped branch fix/976-level-once-1217)

Updated: 2026-12-18
Commit: fix/976-level-once-1217 (option 1, revised after bake1217zk and for HS.56)
Implemented: footprint_levels.decide() decides each level once after the floor cuts and before the contract; stamp() lays it into
height_fine.bin under the footprint's cells through land_mask.write() (not the rooms' blocks, the doors' whole thresholds, the water,
the laid mouths) only where seats() seats it: its level within SEAT_LIMIT of the mean of the land the planes stage shaped under its
free cells, and none of that land more than SEAT_LIMIT above it (no cave roof, no summit under a gem). An unseated footprint keeps that
land and is reported in `on_the_land`; `left_off` judges the laid footprints only. A miniature's footprint is stamped as any other.
closed_sides and the exits rule measure the stamped land; final() reads their letters for `meets` and `left_off` only (ADR 0423, revising 0288, revised 2026-12-18). The land stage lays
no footprint level (land_lay.laid()). The second acceptance line is on main.
Review fixes (review-976): storeys passed inside `decided`, doors' thresholds kept, stamp through the one writer, land_lay's footprint
level removed, facts row space.ground_level names the stamp and the seat.
Round 3 (bake1217zk reds: 14265 east face behind, valley-cave pit, LH.6, 112509 south rim): each was a footprint stamped far off the
shaped land or under its cover; the seat leaves them on the land. HS.56 (97472 over 16350) is not the stamp: the-east-gate-of-moria
is a miniature (never stamped); its front room 16292 rose 60.35 -> 61.49 because land_lay no longer lays the footprint cell beside it
at that room's floor before the room planes. Open for the coordinator: not fixed here (no early lay).
Round 4 (HS.56, the Stabilize session's decision): a miniature's footprint is a footprint like any other: stamp() has no miniature
exception, so the decider's level (the front room's floor) is laid where seats() seats it, and an unseated one keeps the land. Caveat:
the room floors are solved before the stamp, so in bake1217zk the-east-gate-of-moria's level is 61.49 (16292's solved floor), not
60.35; the stamp lays 61.49 and moves neither 16292 nor 16350; HS.56 likely stays red until the bake shows otherwise.
Round 5 (HS.56, the Stabilize session's decision: option 3): a hand statement is a rule the solve keeps. room_planes.solve() takes the
hand statements; after miniature_levels() it lays every `above` (not a storey's) naming a room it floors as an inequality row on the room
that floor is read from (miniature_levels() `sources`: the front room, or the median member), re-solves, reads the levels again and
then pins them. The statement beats the pin; the level follows the re-solved front. Moving the decision before the room planes was
circular (fix-976 notes, round 5). ADR 0423 revised; facts row space.ground_level.
Round 5, the coordinator's two findings: the stamp keeps every held AWAY gem's bed (footprint_levels.kept() adds
socket_fit.bed_mask(), so it never lays again what planes_join's hold_beds() laid, LH.6), and decide() never stamps a land space
(FEAT.118, spaces.land_spaces(), as land_lay never laid one); its level stands.
Validation: tests/test_miniature_levels.py AHandStatementBeatsTheLevelPin (a miniature's room under an `above` keeps the gap after the
level re-solve; without the rows it does not); tests/test_footprint_levels.py (a held gem's bed is never stamped; a land space keeps
its level and is never stamped; one decision per footprint; a roofed cave footprint is never stamped; a footprint more than
SEAT_LIMIT off the land keeps it; a seated one is laid and left_off stays empty; a miniature's laid at its front's floor where
seated, the land kept where not; the real closed_sides on the stamped land; held land;
no door threshold buried), tests/test_land_mask.py, tests/test_land_lay.py; no bake run.
Next action: the package bake runs tests/test_footprint_levels_baked.py (`left_off` empty) and the four reds' checks
Blockers / unverified: left_off judges every laid footprint of every rule (ADR 0423), not rule 3 alone as main did; on the release letters and land the coordinator's probe counts 51 laid footprints left off (47 by "front open"), 41 in bake1217zk, so tests/test_footprint_levels_baked.py (`left_off` empty) is expected red after the bake: the stamp alone does not make closed_sides close those sides; the moved land unproven until the bake; HS.56 on the world (16292 free under the row, the land
beside the east gate following it) unproven until the bake: the kept run keeps no surface inputs, so no solve-only probe

## Old bugs check 2026-12-17

The second acceptance line is done: planes_faces_stage.py takes the levels from solve()'s result. The first is still
real: the current bake's planes_faces.json `footprint_levels.left_off` holds 12 footprints (among them
a-shabby-stone-well at 21260, 21261 and 21266, entrance-to-the-ruins, in-a-cramped-tunnel at 16353, 16361 and 16439,
and house-7360 at 7371). No code was started: the recorded design question comes first.

## Question: the order of the footprint level and the side letters

Laid into the land, the level changes the land the letters are measured on, while footprint_levels decides the level
from the final letters. Options:

1. (recommended) Decide each footprint's level once, from the letters before the stamp; stamp it; then closed_sides
   measures the stamped land and its letters are final. footprint_levels only reads them for `meets` and `left_off`,
   and never moves the level again. One pass, no loop; a level differs from today's where the stamped land changes a
   letter rule 3 used.
2. Keep "the final letter wins": stamp, measure, decide again, until the levels stop changing. Exact, but it is a loop
   whose end is not proved, and a bound on it would be a clamp.
3. No stamp: closed_sides closes a room's side toward a footprint whenever the room stands more than a step off the
   level. Smallest change, but the player sees a face where today there is a seam and the land itself stays unlaid.

## Decision: option 1 (the Stabilize session, 2026-12-17)

Round 5 decision (the Stabilize session, 2026-12-18): option 3, "A hand statement is a rule the solve must keep: miniature_levels and
its re-solve with level pins honour the hand statements on the rooms they pin (heights_hand.json "above"/"below"), in the one place the
pins are made, no HS.56 special case. If a pin and a statement conflict, the statement wins and the miniature's level follows the
solved front." ADR 0423 revised.

The Stabilize session chose option 1, a technical order and not a visible decision of the user: the level is decided once from the
letters before the stamp, stamped, and the letters closed_sides measures on the stamped land are final; footprint_levels never moves a
level after the stamp. One pass, no loop, no clamp. Recorded as ADR 0423 (revises 0288's order).

Revision (the Stabilize session, 2026-12-18, after the bake1217zk reds): the decision also decides which footprints are laid. A
footprint is laid only where it is seated on the land the rooms and the hand shaped (within SEAT_LIMIT, no cover over it); an unseated
footprint keeps that land. The seat rule is named once (footprint_levels.seats()) and owned by decide(); left_off judges the laid
footprints only, so the first acceptance line reads "every laid footprint". ADR 0423 revised.

## Reconciled 2026-12-18 (Stabilize)

Parked 2026-12-18: the closed_sides/left_off measure must change before it rides; branch fix/976-level-once-1217 @ 5726e16300
(round 5). Its own probe expects 41-51 footprints left_off after a bake, so tests/test_footprint_levels_baked.py would turn a bake red.
The coordinator keeps it out of every package. Status open, no stage. Orga's stopped attempt: <storage>/tmp/fix976b.

## Re-measured 2026-12-23 (fixer)

On the release land of 2026-12-23 (heights.json and found.json spaces), the branch's left_off (every laid non-miniature footprint, not rule 3 alone) holds 97 footprints / 166 room sides before any stamp (main's rule-3 measure: 11). 136 sides have no walked exit across and could close by the land's rule once the level is laid (unproven without a planes-stage run). 30 sides in 24 footprints carry a walked exit through the side toward the footprint (a-shabby-stone-well 21260/21261/21266/21279, house-7360 7371, cosy-farmhouse 120877, rough-cavern 115325/115327, hideously-decorated-lair 115165/115191, ...): closed_sides keeps an exit side open (exit_across), so no stamp can close them and one flat level cannot meet rooms 2.4-16 apart. The first acceptance line needs the user's decision on what the player sees there. Main's land_lay lays footprints again (MAPEDIT.1463 ground_room), conflicting with the branch's removal; main's footprint check (world_rules.footprint_faults) does not judge left_off. Branch unchanged at 5726e16300.

## Order 2026-12-30 (the user)

30 Dec, the user on the seams beside large structures (a short slope or steps where one can walk through, a rock or earth face where one cannot, asked by Bugfixing): 'c Is this really still the case? This should have been fixed with special places and house kits foundation for homes. FIx it'. Counted in the released bake of 30 Dec (data/world/planes_faces.json footprint_levels.left_off): 94 structures, 163 rooms beside them stand more than a step off (132 cliff sides S, 28 T, 3 F), against 88 and 153 on 23 Dec. That counts records, not gaps a player sees: pictures of a sample come first, then the cause, then the cure.
