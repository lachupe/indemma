---
id: "FIX.659"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "user"
stage_note: "verified by shots 2026-12-02: 1151 east no model on the water; 109989 trunk on its deck, no gap; 972 west no hut (no_ground row, which the acceptance allows); the missing houses are a separa"
verified_before: "2026-12-02"
---

# FIX.659 — House models of FEAT.271 step 3 on water or in the air: Shelter 1152 and A Small Hut 973 on water, Hideout inside a Tree 109988 floats 0.7 (rules_build_smoke)
## Goal and scope

Three house models that FEAT.271 step 3 (e78152270, landed in s1125t) made instances stand where rules_build_smoke's R2 (ModelFooting)
forbids them, each by its own mechanism of the bake's building rows (bake/building_fronts.py, mouth_seats.json `buildings`) and their
stand (src/runtime/world/building_front.gd: a stood front is never moved off water, no foot raised):

- space:house-1152 Shelter (Timbered_House), entered east from 1151, a river room (rr-6 water). Row `1151:east`: `inside: true, laid:
  false`, "another's land under it (a walk, water or a stand area)": no seat beyond the line, so the model stands inside 1151 on its floor,
  which is the river. Same class as the exception 105039 ("a legend home entered from the water: no ground for a house") in
  tools/place_by_hand/house_exceptions.json, but by rule.
- space:house-973 A Small Hut (Small_Cabin), entered west from 972 (flat). Row `972:west`: `inside: true, level: true`, again "another's
  land under it"; the cells round (67, -56) are water in classes.bin, and the model's footprint inside 972 takes wet points.
- space:house-109988 Hideout inside a Tree (Tree_Trunk_Giant_Chamber, the hand's 10.32 x 10.26 row), entered north from 109989. Row
  `109989:north` laid with `fill_most 2.84`, but its last laid line (fine row 2920) has holes (points 4882, 4886-4887 not laid, beside
  the stairwell way 11725 up at (250, -182)); the model hangs 0.7 over the lowest land under its footprint, no foot.

## Acceptance

- By rule, not per room: a house row with no ground (its way in from the water, or the row's land not laid under the whole model) gets no
  house model (house_waves refuses it, as the water legend home), or the bake lays/raises its land under the whole row; one function read
  by the bake stage and by rules_build_smoke.
- The KNOWN FIX.659 lines and the three entries in rules_build_smoke's known list are gone.

## Validation

Godot smoke `rules_build_smoke` (tests/run_all.sh --no-cache --out=DIR rules_build_smoke) on a baked world: no KNOWN FIX.659 line, then
the entries dropped from the known list.

## Decisions and evidence

Found at the s1126a landing (2026-11-26): its quick gate ran rules_build_smoke only because FIX.652 changed the test file; s1125t's gate
after its bake ran 0 Godot tests ("tests: none changed"), so the reds landed on main unseen. Not made by s1126a: the three spaces'
records (found.json, layout_hand.json), their rows in mouth_seats.json, room_land.json.gz and height/classes round their cells are
identical in main's and s1126a's worlds, and main's code and test with main's found.json or layout_hand.json on s1126a's world give the
same three reds (storage/tmp/diag-s1126a-{B,C,D,E}). Made report-only like FIX.647-649 (the user, 2026-11-25: exact checks that block
landings become warnings, each until its ticket is fixed).

Fix (2026-11-26, decided by the worker): the rule lives in the bake's front stage, not in house_waves. house_waves is a dry run on a baked
world: a space it refused would leave the next bake without the row that refused it, and the next dry run (which sees no water) would
propose it again. bake/building_fronts.py now (1) refuses a strip inside the doorstep room with water under the model's box, at the floor's
height too (972 W slid 4 units along onto dry floor and keeps its hut); (2) refuses a seat beyond the line whose 25 samples the game reads
would hang more than AIR_KEEP over the land laid (109989 N: the line's held low points hung the trunk 0.7; it now stands at the 0.75 share,
7.74 x 7.7, laid); (3) where no seat is left on dry, laid land, writes the row's `no_ground` with the reason (ground_of(): water under the
box, or an inside row with nothing levelled hanging over AIR_KEEP). The game stands no model at such a way (BuildingFront.no_ground(), the
one reader: stand_front() and RoomExits.inside_fronts()), and rules_build_smoke fails any model drawn at a row with `no_ground`. Shelter
1152 (1151 E, the doorstep in the lake) is the one such row: its instance has no outside model, as a legend home entered from the water
draws none. Census on the preview bake (land step): 246 rows, 243 identical to main's, the 3 changed are exactly these three; towers,
gates, chapels and every other house unchanged; `no_ground` 1 (1151:east).

The exception 105039 stays: it is a legend home row of house_waves (front 13453 down, no building front row in the bake), and
tests/test_house_walls.py wants a named exception for a refused walled row; the bake rule does not reach it.

## Handoff / resume

Updated: 2026-11-26 CET
Commit: fix/batch-b (see the commit "FIX.659: ...")
Implemented: bake/building_fronts.py ground_of() and the two seat refusals, row key `no_ground`; BuildingFront.no_ground() read by
stand_front(), RoomExits.inside_fronts() and tests/rules_build_smoke.gd (new check, the three known entries gone); unit tests in
tests/test_building_fronts.py
Validation: python3 -m unittest tests.test_building_fronts (35 OK, +2), related house/city tests OK; tools/preview_bake.sh --steps=land
--then=rules_build_smoke PASSED: floating 0, on water 2 (KNOWN FIX.647, FIX.649 only), fronts with no ground 1, no KNOWN FIX.659 line
Next action: land with a bake from the land stage (mouth_seats.json and the land under 109989 N and 972 W change); pictures of 109988,
973 and 1151 after landing
Blockers / unverified: no picture (captures not confirmed); the look of Shelter's way with no outside model is the user's to judge

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: the pictures of 1152 show only the Shelter's interior (planked walls, stone floor) in a void; the complaint is the outside house model standing on the river at 1151, the hut at 972/973 and the floating tree at 109988, none of which are pictured.

Look at: Room 1151 east (no house model on the water), 972 west (A Small Hut not on wet points), 109989 north (Hideout tree on its ground, no 0.7 gap).

Pictures:
