---
id: "FIX.708"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "fixing"
stage_note: "verification 2026-12-01: failed, see the record"
---

# FIX.708 — Four portal fronts float 0.60-0.86 over the ground: 109989 N, 10341 W, 110813 S, 118302 N (entrances_smoke on main)
## Goal and scope

Four portal front models stand over the ground by more than FLOAT_LIMIT: space:house-109988 109989 north 0.60,
space:inside-a-house 10341 west 0.64, space:rundown-entryway 110813 south 0.63, space:smugglers-hovel 118302 north 0.86 (front rows;
110813 S is an inside front a fine point short of its line on a cliff edge, B3/B11).

## Acceptance

- Each front's model stands on its ground (a level pad under it, bake/building_fronts.py), none over FLOAT_LIMIT.
- entrances_smoke passes with the row removed from its known list.

## Validation

tools/quick_gate.sh entrances_smoke on a baked world.

## Decisions and evidence

entrances_smoke on origin/main 2026-11-29 and on the s1129j bake: the same four; not from caves/b3-seats. Reported, not failed (FLOAT_KNOWN_TICKETS) until fixed. Block B11 (docs/tasks/blocks/BLOCKS.md).

## Handoff / resume

Updated: 2026-11-29 (+01:00)
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: 2026-11-30 (caves/b11-front-pads): the two causes below, in bake/building_fronts.py (AIR_KEEP, class_wet(), deck_plate()); the preview bake shows the result.
Validation: none.
Next action: Coordinator's preview step: tools/preview_bake.sh --steps (the land stage's building fronts) then rules_build_smoke + entrances_smoke; both checks green: remove FLOAT_KNOWN_TICKETS' FIX.708 rows from tests/entrances_smoke.gd then.
Blockers / unverified: none

2026-11-29 evening: space:stone-cottage 113777 north floats 0.60 too, on main's code with the s1129k land (a hand model,
Cosy_Hut.glb; its row 5.5 x 4.12 laid). Added to the known list.

2026-11-30 (caves, trial-b3-2b-v2): rules_build_smoke "No portal model floats over its ground" and "No portal model stands on
water" give the same rows with main's own code on main's world (6d157ea24-based, /home world) and with caves/b3-2c on its trial
world: floats Green Street 0.6, Hideout inside a Tree 0.6, Inside a House 0.6 (main only), Rundown Entryway 0.6, Smugglers Hovel 0.9,
Stone Cottage 0.6; on water: Shelter (house-1152), Smugglers Hovel. Main's class, not from B3 2b/2c (2c's no-plinth rule changes none of
them). Fix at the source in B11 (the front's pad is the bake's, building_fronts.py).

2026-11-30 (caves, B11 worker, found at the source; the census on the trial world reproduces the game's numbers to 0.02): TWO causes, none in the game.
1. AIR (Green Street 1855 S 0.59, Hideout 109989 N 0.60, Rundown Entryway 110813 S 0.64, Stone Cottage 113777 N 0.64): lay() kept a seat whose box
   hangs up to AIR_KEEP 0.65 under the floor (box_air(): the lowest of the game's 25 samples); the check lets FOOT_LEAST + 0.05 = 0.55. The seat's
   back edge reads the land behind the pad. AIR_KEEP is now 0.5 (the game's FOOT_LEAST): a seat over it takes the next share or spot.
2. WATER and FLOOR. (a) Shelter 1151 E and Smugglers Hovel 118302 N stand on water of classes.bin (25 of 25 and 10 of 25 points) that the bake's
   water sheet (`wet`) did not hold: the game's ModelFooting.wet_points() reads classes.bin; lay_all() now holds class_wet() for a front no wider
   than the game moves off water (12). (b) 118302 is a pier room: the game stands the model at water.json `decks` (6.37), the bake laid the
   land at the plate's plane, the water (5.87): 0.5 air before the 0.36 of the land's own slope = 0.86. lay_all() frames a deck room's front on its
   deck (deck_plate()).
tools/seat_census.py's notes now say `air` and `(classes N)` per front (flags unchanged: seat_under only falls); rooms: python3 tools/seat_census.py WORLD
--rooms=109989:north,... Before, on the s1130 trial world: fronts with air over 0.5: 9 (1855 S .59, 109989 N .60, 110813 S .64, 113777 N .64,
104575 S .52, 12075 W .57, 3081 N .59, 9743 W .58), classes water under a front <= 12 wide: 108356 E, 1151 E, 118302 N,
3081 N, 8557 E (118302 N also its deck 0.5). The rest of the 8 rooms: 10341 W is 0.42 on this world (the 0.6 was main's own land, the same rule).
Closed/marked by the wide round 2026-12-03: bake/building_fronts.py AIR_KEEP :93 (FIX.708 rule, comment :40, :96); tests/test_building_fronts.py passes on arch 2026-12-03; visible. Status needs-verification.

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: 109989 shows the tree-stump front north of the wooden floor from high above; a 0.6 gap under a front cannot be seen from this height, and the note says the fix sits on caves/b11-front-pads (Commit: none), not plainly on main. 10341, 110813 and 118302 have no pictures.

Look at: a low side view of the fronts at 109989 N, 10341 W, 110813 S and 118302 N, and entrances_smoke / rules_build_smoke float rows on main

Pictures:
