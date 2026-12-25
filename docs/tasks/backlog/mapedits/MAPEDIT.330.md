---
id: "MAPEDIT.330"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.330 — Blue Mountains gate (Marble Staircase 86): the gate front sits in a tall dark slot cut into the mountain; the watchtower stands on a dark block at the river

## Request

Request: The user, 2026-11-04, in game (the river try copy, feat/197-rivers b4 bake + FIX.368): "The BM gate needs some fixing." Seen from above Marble Staircase 86: the Dwarven Halls' gate front is set deep in a narrow vertical slot of flat dark rock rising far above it, like a cut column, not a carved entrance in the mountain face; scattered boulders and a short stair in front; the watchtower beside the road stands on a dark square block at the river's edge. The user clarified: "the mountains left side (skin or tone) and the gate": (1) the mountain left of the gate wears a different skin/tone from the rest (banded tan-brown sandstone layers against the blue-grey rock on the right), so it reads as two unrelated mountains; (2) the gate itself (the dark slot). The tower is not part of the request. The user, later: "Plus i guess the whole mountain range is more like bluish coloured?": the Blue Mountains (Ered Luin) as a whole should read blue-grey, a range-wide rock tone, not only round the gate.
Rooms / stable keys: 86 Marble Staircase (exits east, west), the Dwarven Halls of the Blue Mountains instance (35 rooms); the watchtower and the river beside the road. Related: MAPEDIT.159, 160, 161 (the Blue Mountains city), FEAT.96 (Meshy entrances that look bad).
Expected result: a dwarven gate carved into the mountain face at the head of the road (the face around it continuous rock, no dark slot); one rock skin and tone across the mountain round the gate (the Blue Mountains' own blue-grey rock, as a tone for the whole range by area/zone, not a hand patch here; the left side's banded sandstone face is wrong there: check its face family / paint class, FEAT.196 P6 face families).

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: <before → after; reason/evidence>
Undo: <script/diff/journal and this ticket's touched entries>
Undo restores: <before values; if the journal undoes only the batch, retain a per-ticket inverse>
Dependencies / unresolved choices: <IDs or none>

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: <expected result met, outstanding issue or not checked>
Focused checks / batch quick gate: <shared report link; relevant verdicts>
Found refresh: <not needed, pending or completed; designated writer/shared evidence>
Visual acceptance: <not inspected, requested off-screen or user accepted; named view>
Branch / SHA / dirty paths: <shared handoff link or record>
Status / next action / blockers: <per-ticket result>

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e1-blue-mountains, branch mapedit/1107-e1-blue-mountains): the left side's tone: blue slate rock spots RH.10-12 round the ridge (the tan banded flank beside RH.3's blue tops), and the hold model capped (model_height 12) so the gate stands as a block at the head of the road, no tall dark slot of model. Left: the range-wide blue tone by area/zone (the Lhun Valley area's pale limestone rules the rock round the gate because the Blue Mountains area's rooms stand in the instance, not the world frame; regions.json/face families, track FEAT.196 P6) and the gate carved into a continuous rock face (openings/model track). Visual acceptance: pending.

Outcome 2026-11-07 round 2 (batch e1-blue-mountains, branch mapedit/1107-e1-blue-mountains, after the verifier): the hold model (Blue_Mountains_Hold.glb) is the grey slab that climbs the face over the gate (still so with model_height 12): the front Portal of the halls now says look none (tools/place_by_hand/mapedit161_halls_passage.json), so the model no longer stands there, and 86's west side carries the installed dwarven rock-face doorway prop (hand_20261107_e1_blue_mountains.json, line map:86). Left: the banded tan sandstone of the ridge and the south flank: it is the face/strata look (face families, FEAT.196 P6), not the region rock map; RH.10-12 only paint the region rock and change nothing there, so they are no fix for it; the range-wide blue tone by area is that track's. The gate as a carved opening in a continuous face stays with the openings track. Undo: drop the portals line of the halls space, the 86 line of the 1107 spec, RH.10-12. Visual acceptance: pending.

## Outcome 2026-11-12 (branch fix/blue-mountains; the user's report from End of the Worn Trail 87, screenshot 7)

Causes. (a) The gate stood apart: the halls' front Portal said look none (a hand line), so the edge bake made the way at 86 W an open way with no mouth and nothing raised behind it; the hand's summits LH.4/8 are never stamped on a room's cell, so the mountain ended a cell short of the gate, and the gate was a hand prop (dwarven rock-face doorway) standing on the grass before it. (b) The blue was four hand rock spots (RH.3, RH.10-12) in 4a5d7a, chosen bluer than the area's own 5a6068. (c) The spots tint only circles; the rest of the mass took the Lhun Valley's limestone from the foothill rooms at its foot (the Blue Mountains area's rooms are all in the instance, none in the world), and the faces between those rooms and the summits were drawn as the hills' brown clay (face_kinds: a hill room beside open land).
Fix (rules). A named range's rock covers its mass: rock_hand.json `ranges` (the Blue Mountains: LH.4, 8-11, 40-44), RegionRock paints the area's land whole over every summit cell and eases it out; the spots are deleted and tests/test_rock_ranges.py forbids a spot on a range. A face against a hand summit is the mountains' rock (bake/face_kinds.py SUMMIT). A way the hand's site seats in raised land is the inset in the face the bake raises (DoorLook.piece_of(); the front way drawn as the inset, CaveMouth.front_shown()); the halls' site in instances_hand.json seats 86 W in a rock_face; the look-none line and the 86 prop are removed (layout_hand.json and their specs).
Needs: the next bake (edges, mouth land, faces); the rock tone is read at load. Visual acceptance: pending the check round (87 and 86).
Undo: revert the branch's data lines (rock_hand ranges -> RH.3/10-12, instances_hand row, layout_hand portals line and 86 prop).

## Update 2026-11-13 (ThinkPad worker, tickets from the user walk)

2026-11-13: the entrance size class and the grey slab door class share a cause; FIX.483 (slab: too big, wrong material, does not open) lists 12780, 13351, 12998, 12864. TW14 (size words ignored, 6556 narrow taller than its hill) goes together with this ticket (user reorder 11-13 ~16:40).

## Merged in 2026-11-17: MAPEDIT.162 (Bluemountains gate should be part of the ridge to the west, i guess the ridge should be cl)

Request 83f0ea202eb0660d78d547fcb6a5d059, 2026-10-28T21:50:48Z, viewing room 86 Marble Staircase (mume:9349375, cell 32,-45,0): "Bluemountains gate should be part of the ridge to the west, i guess the ridge should be closer"

Outcome lines kept (the 2026-11-12 outcome of MAPEDIT.162 is the same text as this ticket's own 2026-11-12 section):

Outcome (2026-10-29): a hand summit LH.4 in data/overlays/land_hand.json (centre 28,-45, radius 3, height 32, steep toward east 1.6) raises a ridge right behind the gate of the Dwarven Halls (west of 86, over the hold's front) so the mouth reads as cut into it. It shows ONLY after the next release bake; height and place are a first estimate (86's floor is 10.6, about 21 under the crest), to be tuned at the look. The gate model and portal did not move. Undo: drop LH.4 from land_hand.json. Look at: after the release bake, the gate against the ridge to its west. Batch: branch mapedit/batch-160-164 (one Blue Mountains batch, 2026-10-29, the user's choice "one batch, my read"; specs tools/place_by_hand/mapedit160_164_blue_mountains.json and mapedit161_halls_passage.json; land_hand.json LH.4). Visual acceptance: pending.

The user's look (tools/verify_tickets.py review page): reject. mountains are too narrow on the west side, mountain south is still a sandy one. The entrance left a huge gray smearing clay like thing up to the mountain top, from the entrance to the top. I havent seen the entrance on the screenshot either. There seems to be some systematic issue with this - add a fake room if needed?

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e1-blue-mountains, branch mapedit/1107-e1-blue-mountains): gate and ridge: five more hand summits LH.40-44 (data/overlays/land_hand.json) deepen the range behind the gate west, south-west, north-west and north (joining the mountains north of the Nan Duin), so the ridge is no thin wall on the west; blue slate rock spots RH.10-12 (rock_hand.json) over its flank and the south mountain (the "sandy" south); the hold model of the gate is capped (model_height 12 in mapedit161_halls_passage.json) so it no longer stands as a grey slab climbing the mountain face (the user's "gray smearing clay like thing"). Summits show only after the next release bake; the rock spots and the model cap are read at load. Undo: drop LH.40-44, RH.10-12 and the model_height line. Left: the entrance itself as a carved gate cut into the rock face (a model/openings track: the installed module dwarven-tunnel-portal, FEAT.67/FEAT.96); no fake room added. This batch's captures did not include room 86, so the gate and rock were not looked at after the change. Visual acceptance: pending.

Outcome 2026-11-07 round 2 (batch e1-blue-mountains, branch mapedit/1107-e1-blue-mountains, after the verifier): the grey slab was the hold model; it is taken out (see 330: Portal look none) and the opening prop stands at 86's west side, so the entrance can be seen; the banded sandstone south flank is the face-family track (FEAT.196 P6, see 330), not hand data. LH.40-44 still need the bake. Undo: as 330 and drop LH.40-44. Visual acceptance: pending.

## Merged in 2026-11-17: MAPEDIT.177 (this entrance is still looking not so nice. It just stands here in the open, whilst it mus)

Request 4ba20ae54b88d78f99c38e299ca327ca, 2026-10-31T11:50:44Z, viewing room 86 Marble Staircase (mume:9349375, cell 32,-45,0): "this entrance is still looking not so nice. It just stands here in the open, whilst it must be an entrance into the mountain. and behind it is also nearly nothing. Please, \"grow\" some mountain behind at least as a join to the mountains to the north. Make the high enough also mountain looking, with points and sharp edges."

Outcome lines kept (the 2026-11-12 outcome of MAPEDIT.177 is the same text as this ticket's own 2026-11-12 section):

Not done in the 2026-10-31 batch: growing a mountain behind the Marble Staircase 86 is a terrain change (the land layer and a bake), its own scope. Open.

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e1-blue-mountains, branch mapedit/1107-e1-blue-mountains): the mountain behind the entrance is grown by LH.40-44 (as 162; peaks 62-78 in radius 2-2.8, with LH.8-11 already there) as a join to the mountains north, and its rock is blue slate (RH.10-12). Shows after the next release bake; height and place are estimates. Undo: drop LH.40-44, RH.10-12. Left: the sharpness of the points (summits are smooth domes, the bake's noise only) and the gate carved into the face (rock/face-family and openings tracks). Visual acceptance: pending.

## Outcome 2026-11-23 (branch fix/bm-gate; preview bake and pictures, not landed; closing is the coordinator's)

Causes, each traced to its drawer.
- The tower of dark blocks with the doorway on top: `ModelFooting.inset()` read the place's record, whose `model` is still the hold (Blue_Mountains_Hold.glb), while the way shows the built inset (`CaveMouth.front_shown()`). It returned at once, so the baked seat (86:west, 5.4 past the side) was never used: the frame stood at the highest land under its footprint (51.4; 86's floor is 41.0) on a foot of rock 10.8 tall. This is why the earlier look fixes did not hold.
- The grey smear: the mountain's face was the chalk family. 260 and 515 read "limestone" (515's "marble cliff"), the face rule gives a read stone before the mountains' rock, and the mouth's face takes the family beside it. Chalk's fluting ran down a 40-unit face.
- The planks: a `town_wall` coarse chain chosen with the halls' CITY rooms at their MMapper cells. Their edges are unmarked as off the land, leaving 86 S alone with the mark, and a wall with no words is a palisade.

Fix (rules). A hand-modelled place's way that shows the built inset in a laid pocket takes its seat (`ModelFooting.inset()` reads the way's baked piece). A face on a named range's mass is the range's rock, ice excepted (`face_kinds.range_cells()`). A town wall chain with no CITY room left on the land draws no wall (`coarse_bodies.unmark_walls_without_city()`).
Other places changed: 5706 W meets the seat rule, its picture is unchanged; 11214 W loses its stray town wall; face family to rock on the sides of 86, 87, 259, 260, 261, 514, 515 only. Room floors: none moved over 0.01 (21,196 rooms).
feat/prominent-gate: not merged. Its ring-0 fix is on main already; the rest is the Wolf's Gate's own data and hidden doors, and conflicts in gems_hand.json. This gate already uses the same mouth, frame and pocket.

Open, the user's call: **no door leaf at 86 W.** MUME has no door on 86 W or 85 E, so the game has no state to open one, and a shut leaf would stand across a way that is always walked. The real iron doors are 85 W to 77, and they draw and open (picture). Options: leave the dark arch; two iron leaves always standing open (client code, no new model); or a leaf showing 85 W's state.
Undo: revert the branch's commits. Visual acceptance: pending.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. 86 floor 41, mountain face to 82 one cell west; no door at 86 W in MUME (iron doors are 85 W). Last word was a reject; the slot fix came after it. guard: none Owed: a picture after the next bake (Recommend: accept the dark arch with no leaf at 86 W if the picture shows the gate set in rock. Capture MAPEDIT_330:86:orbit:270:0.35:48).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
