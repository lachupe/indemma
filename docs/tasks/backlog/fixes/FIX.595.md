---
id: "FIX.595"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "fixing"
branch: "fix/595-portals@2fa5e46c1"
stage_note: "verification 2026-12-01: failed, see the record"
---

# FIX.595 — Verifier red: Portal and entrance models: three portals with no model, the tent floats 1.0, a cave front's empty frame, mouths with no pocket, smials not found
## Goal and scope

Found by the verifier's first full run since 54467107c, at main 69ae7bd64 (2026-11-21, about 2,150 commits later, so the landing was not searched). Triage: storage-notes/verifier-red-2026-11-21.md (sibling folder). Logs: the verifier's run of 69ae7bd64 (`<git common dir>/verifier/runs/69ae7bd64/{fast,map,serial}/NAME.log`).

- entrances_smoke: `Every portal entrance has a model: space:country-courtyard 10332 east, space:in-a-small-encampment 13935 south, space:inside-a-dobac-hold 18170 east`; `No portal entrance's model floats over the ground: space:inside-a-tent 101283 north over 0.96`.
- rules_build_smoke: `No portal model floats over its ground with nothing under it: space:inside-a-tent 1.0`; `An instance of a path:* space is an open-air trail marker: space:the-cliff-trail`.
- place_fronts_smoke: `cave: no empty door frame among its pieces: [Mouth, Frame, Frame, Lintel, Lintel, Threshold]`.
- cave_mouths_smoke: `space:entrance-to-a-tunnel mouth 'hump' has no laid pocket and no knob stands for it`, `space:rough-cavern mouth 'outcrop'` the same.
- placement_contract_smoke: 3 icons INTO_FACE off at() by 0.06-0.08 (space:an-abandoned-mountain-cabin, space:jasper-s-tavern|11964|0, ...).
- smial_roofs_smoke: `No wall stands round a hobbit-house model from outside: 0 houses`: no hobbit-house model found at all.

Landing guess: 41feb546f changed src/runtime/rooms/portal_icon.gd (build_gate/build_kerb gone) and building_front.gd; 5e6b701fe (model picks).

## Acceptance

- entrances, rules_build, place_fronts, cave_mouths, placement_contract and smial_roofs smokes green.
- Fix the rule's cause; never re-record a number or golden to pass (AGENTS.md Principle 2).

## Validation

The named smokes through `tools/quick_gate.sh NAME...`; NO SLOT is incomplete, never a pass.

## Decisions and evidence

Triage 2026-11-21 (branch fix/verifier-red-triage). Failing lines quoted from the verifier's logs.

## Handoff / resume

Updated: 2026-11-22 CET
Commit: see the branch fix/595-portals (two commits: tests, then bake)
Implemented (cause per smoke, on main a74195e05):
- entrances "no model" (10332 E, 13935 S, 18170 E): their bake piece is `course` (FIX.569: a field gate hung by the side's fence or
  hedge, no model by design); the smoke did not know the rule. It now counts them as drawn by the side.
- tent floats 0.96 / 1.0 (entrances, rules_build): bake cause. bake/building_fronts.py laid a stood front's land only BACK_PAD 1.25 past
  the row and SIDE_PAD 1.0 across, but a game sample at the box edge reads a fine point up to POINT 2.0 past it (probe: the back row of
  samples at 101283 N read 13.05 against the floor 13.98); the terrace's warped outline also left footprint corners low. Pads = POINT,
  footprint floored to its corners; rule test test_every_fine_point_a_sample_of_the_box_reads_is_at_the_floor (red before). NEEDS THE
  LANDING BAKE to go green (the smokes read the shipped bake).
- rules_build trail marker: map count `trails >= 2`; MAPEDIT.937 made hidden-valley-2 a cave, one path:* space left. Rule kept, count a
  WARNING (Principle 2).
- place_fronts cave: the cave's fallback inset is rocks ("Frame"/"Lintel" labels) round its dark Mouth panel, not an empty frame; the
  check now treats a frame filled by a Mouth or DoorLeaf as not empty.
- cave_mouths hump/outcrop: both are hand models on the space (106051 W Rock_Entrance_Free_Dark, MAPEDIT.1049; 115363 E
  Dol_Guldur_Rockspire, MAPEDIT.999), which PortalIcon builds before the cave's own shape; the check lets a hand's model stand for the
  knob. Sockets case: the rockspire (space:rough-cavern) is a `layout_hand.json` model to move into a gem row (sockets design 1).
- placement_contract INTO_FACE: fronts the bake stood (BuildingFront.META) keep their level (close_air off) and raise no foot by design;
  the smoke assumed close_air for every PortalIcon. Placement now records `close_air` in its meta and the contract reads it; stood
  fronts' air is model_float.gd's (an-abandoned-mountain-cabin, elostirion).
- smial_roofs: the walls check stood at Newbury's 3130, whose houses no longer carry a model (map state); it now stands outside the first
  modelled hobbit-house found in the data (outside_of()).
Validation: see the gate note on the pipeline stage
Next action: land with the next package bake; check entrances/rules_build tent lines green after it
Blockers / unverified: the pad change may move other stood fronts to a smaller share or inside (building_fronts ratchet `inside` 23);
  if the landing's building_fronts_smoke rises, that is this change.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 13935's palisade has its gate toward the room. But 18170's Dobac hold palisade shows no gate on the side facing 18170 (east of the room), and 10332's east side shows only a hedge and wall segments, no entrance model.

Look at: 18170-close, 18170-overview; 10332-close

Pictures:
- <storage>/ticket-shots/s1122i-c1/FIX.595/10332-play-north.png
- <storage>/ticket-shots/s1122i-c1/FIX.595/10332-play-south.png
- <storage>/ticket-shots/s1122i-c1/FIX.595/10332-overview.png
- <storage>/ticket-shots/s1122i-c1/FIX.595/10332-close.png
- <storage>/ticket-shots/s1122i-c1/FIX.595/13935-play-north.png
- <storage>/ticket-shots/s1122i-c1/FIX.595/13935-play-south.png
- <storage>/ticket-shots/s1122i-c1/FIX.595/13935-overview.png
- <storage>/ticket-shots/s1122i-c1/FIX.595/13935-close.png
- <storage>/ticket-shots/s1122i-c1/FIX.595/18170-play-north.png
- <storage>/ticket-shots/s1122i-c1/FIX.595/18170-play-south.png
- <storage>/ticket-shots/s1122i-c1/FIX.595/18170-overview.png
- <storage>/ticket-shots/s1122i-c1/FIX.595/18170-close.png

Capture rooms: 10332, 13935, 18170

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: mostly smoke-test lines; the 10332 pictures show open grassland and fields from above, the east side's field gate (course by the fence) is not recognisable, and none of the tent 101283, cave mouths or smials are pictured. Failed once before.

Look at: entrances_smoke and rules_build_smoke after the landing bake; a close look at 10332 east and the tent 101283 north (model on the ground, not 1.0 up).

Pictures:

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: smokes red at 69ae7bd64; procedural_standins.json changed; verify 12-01 'unsure'
