---
id: "FIX.841"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
proven: "470966baa114 2026-12-11 redhorn_pass_smoke,test_story_steps_held.py,test_water_falls.py"
closed: "2026-12-12"
---

# FIX.841 — The story breaks walked steps and stated drops on the Redhorn road (redhorn_pass_smoke red)
## Goal and scope

redhorn_pass_smoke has been red on main since at least 2026-11-21 (the steps then 9.8 to 14.4, FIX.596's hand chain HS.695-702 cut
them to 4.9): three steps of the road over the walked limit (15266-15269 4.9, 15267-15275 4.9, 15275-15276 4.8 against
rough_step_max 4.6), 15269's west side ("Beyond the western edge of the trail, the ground slopes very sharply down") 4.1 over 15262
where the words ask a cliff, and 15257's bush 0.25 over the ground drawn under it. It blocked the doors package (FIX.793 S3 + FIX.794).

Owned paths: bake/story.py (story_enforce(), story_hold_steps()), bake/area_solve.py (drops_across(), drop_rows()), bake/room_heights.py
(the solve's `drops_across`).

Fact and owner: the rooms' floors are the height solve's (world_bake.py solve stage: room_heights() then the story, bake/story.py
story_enforce()); no facts row names them yet. The walked limit's one source stays bake.json heights.rough_step_max (bake/grid.py); a
hand drop's one owner stays the area layer (bake.json facts.areas.<area>.drops: drop_land() for the land, drops_across()/drop_rows()
for the room across). No other writer.

## Acceptance

- Every walked step the first solve kept within its limit is within it after the story (to STEP_HOLD_TOLERANCE), except where a full
  bound (an up or down, a hand statement, a face) cannot hold with it, or a room the hand names not would move over STEP_HOLD_REACH:
  those are counted in world.json heights.story.steps_held.
- A hand drop whose side has a room across keeps that room at least MapElevation.CLIFF (5.0) under it, where the first solve left it so.
- redhorn_pass_smoke's road steps and 15269's fall pass, the test's numbers unchanged.

## Validation

The solve stage alone, replayed on the release run 20261203-055829-release-land's fit snapshot (`<storage>/tmp/redhorn/replay.py`,
the release's own reading facts): before, 15266-15269 4.92, 15267-15275 4.93, 15275-15276 4.89, 15269 4.2 over 15262; after, no road
step over 4.65 and 15269 5.42 over 15262. Map-wide against the same replay: 1018 rooms moved over 0.05, 92 over 0.5, the most 4.2
(16252/16253 Narrow Chimney and A Granite Spire, together, their up kept); the full bounds left short 399 -> 58; kept steps over their
limit 585 -> 480. tests/test_story_steps_held.py; quick_gate. The package bake shows the rest (land, props).

## Decisions and evidence

- When and which stage: the floors are the solve stage's (the release's snapshots: solve, land, fine_field and write all hold 15266
  126.56, 15269 121.64, 15267 108.70, 15275 103.77, 15276 98.88). Within it the area solve (redhorn, surface) leaves the steps at
  4.40, 4.60, 4.60; the story moves them to 4.92: HS.699 (15270 at least 0.1 over 15269, free of the story's cap) pulls 15269 down
  9.7 and the crest with it; 15266 stops at the 9.2 cap. The rounds' bounds for a kept walked step weigh 0.3 of an exit's, the solve aims
  STORY_SLACK (0.3) past every bound (16485 a storey over 15276 aims 4.9, the step's bound 4.3), the rounds raise the weight only for
  full bounds, and every round ends at its pass limit: the step's rule ("a step the first solve kept within its limit stays within it")
  never held. Raising the weak bounds with the full ones changed nothing (tried).
- Source fix 1: story_hold_steps(), an exact pass after the rounds over the kept steps and the full bounds together (half each, a union
  as one, a held room still, a room the hand names not at most STEP_HOLD_REACH 1.0 from the rounds' result: a cap of the story's 9.2 left
  15266 unable to follow).
- 15269 stood 13.2 over 15262 after the first solve; the story took it to 4.2 for HS.699. The area's drop (bake.json redhorn drops,
  15269 west, depth 16) carves only land (drop_land(): "texels 0" where a room stands across). Source fix 2: such a drop is a full bound
  of the story, the room at least MapElevation.CLIFF over the room across, where it stands so after the first solve (as face_rows()).
  This is Fable's call C's sense (FIX.798: a stated face read as a height across the side) for the area drops; sides_hand.json's faces
  stay FIX.798's.
- Red 3 (15257's bush +0.25, +0.23 on 2026-11-21) is not the heights': MapProps.seat() lets a plain prop down at most SEAT_SINK.x (0.3) of
  its height, and on 15257's sloping way south a bush's low side floats over the cap. Reported to the coordinator; not in this branch.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: fix/redhorn-steps
Implemented: story_hold_steps(), drops_across(), drop_rows(), their tests.
Validation: the solve replay above; gate on the branch.
Next action: the package bake (doors package) runs redhorn_pass_smoke on the whole world; the bush (red 3) a props ticket.
Blockers / unverified: the land and props stages after the solve on these floors (a bake).

### HS.706 red in the doors package (UI Fixes, 2026-12-03)

The doors release failed its verify: HS.706 (MAPEDIT.721, Wet Grasslands 4296 0.3 over Edge of Marsh 4297) 0.69 short. Traced on the
failed bake's own snapshots (run 20261203-103916-release-land, the fine stage replayed with probes): keep_statements() raised 4296 to 2.96
as before; then water_floors() let it down to 1.97. 4296 is a lone reach of shallows; this branch's story raised its bank 3484 (Trail
below the Scar) from 1.54 to 2.07, so the bank's cut (0.1 under it) came within BANK_DROP_MOST and bank_levels() took the reach down.
bank_levels() ignored the hand's held floors, which room_reaches() and hand_fall_levels() keep. The fix at the source: bank_levels()
never lets a reach holding a hand's floor more than HELD_SHORT under it, by its own bank or a reach upstream (tests/test_water_falls.py
test_a_bank_never_lets_a_hand_floor_down). Replayed on the failed run: exactly one room's water floor changes, 4296 (2.96, the
statement held at 0.30).
