---
id: "FIX.1092"
kind: "fix"
status: "needs-verification"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "At 10972 and 3965 the lid lies over the ruin's pit, on its paving, not at its edge"}
topic_plan: "self"
fast_check: "tests/test_way_head_mouths.py"
deep_check: "catacomb_entrance_smoke alone"
landed: "963421b4cc54 2026-12-19"
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 00", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["catacomb_entrance_smoke", "test_way_head_mouths.py"], "source": "storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "963421b4cc54 2026-12-19", "topic": {}, "recorded_by": "unregistered"}
stage: "live"
stage_note: "Missing to close: the builder's name, to know the review is independent (ticket_review.py attribute FIX.1092 --session=NAME)"
implementers: ["session of commit 963421b4cc, name not recorded"]
---

# FIX.1092 — The hatch lid over a catacomb way down lies flat at its middle's land height and stands over the land downhill (10972)
## Goal and scope

catacomb_entrance_smoke: `10972: the lid of the way down on the land (0.19 over it)`: the hatch over the catacomb way down (RoomExits.build_vertical_door(), Hatch_down) is laid by Placement.lay_point() at the land under its middle; on 10972's slope its downhill foot stands 0.19 over the land (foot -1.04, land -1.23). Not FIX.1091's cause: unchanged by that fix.

Fact and owner: way.lid (owner WayShape.hatch() for its place; its footing on the land RoomExits.lay_lid() -> Placement.lay_on_land()).

## Acceptance

- A way's lid lies on the land under its whole footprint (its lowest edge within LANDED_TOLERANCE), never only at its middle.

## Validation

catacomb_entrance_smoke by name.

## Decisions and evidence

- Seen 2026-12-11 on 470966baa1 and the relshape branch (<storage>/jobs/rs-cata.log). Was green on 2026-12-08 (the c6-main run in storage), so a later land or footing change tilted the ground under it; not traced.
- Cause (2026-12-11): 40b442b0fe (12-10, MAPEDIT.1181/FIX.1061) sizes a way down's lid by WayMouth.cover() (the opening and the
  natural ring) and RoomExits.lid_size(); the wider lid was still laid flat by Placement.lay_point() at the land under its middle.
  12-08: lowest piece foot -0.97 over land -0.94; after: -1.04 over -1.23 (its downhill rail further out on the slope).
- Fix: the lid is laid after its pieces are built, by its whole footprint (RoomExits.lay_lid(): the union of its meshes):
  Placement.lay_on_land() leans it to the land (at most Placement.MAX_LEAN, about the footprint's middle) and lowers it till no
  point of its rim stands over the land. lay_point() deleted (its one caller).

## Handoff / resume

Updated: 2026-12-11 Europe/Riga
Commit: branch fix/release-map-shape-2
Implemented: RoomExits.lay_lid(), Placement.lay_on_land(); lay_point() deleted; facts.json way.lid notes it.
Validation: catacomb_entrance_smoke alone: PASS (10972 foot -1.69, land -1.22).
Next action: none.
Blockers / unverified: on very steep land (13612) the lean is capped, so the uphill edge goes deeper into the land than before.

## Acceptance 2026-12-16: broken

The user's words (tools/accept.py, 2026-12-16-1745.json):

> The foliage is not lying where the entrance is. It is at the edge of the model covering the exit down

## Fix 2026-12-19 (Laptop stabilization)

Updated: 2026-12-19 Europe/Riga
Commit: branch claude/fix-1087-1092-way-lids-ddc0c6 @ 963421b4cc
Cause: at 10972 the way down is a hand's ruin (way_models down: ruined_catacomb_entrance, a way head). RoomWaysBuilder.head_model()
shifts it aside and scales it to fit the room (x2.79, 1.5 aside), but the lid was laid over the built way's footprint (WayShape.hole of
the anchor, 3.1 x 4.5) and then on the land, so it lay across the ruin's edge. The ruin's opening is a pit in its paving near its middle.
Implemented: a way head piece says where it opens: `mouth` in data/props/imported_pieces.json (shares of its box: `at`, `size`, `rim`;
measured from the model's paving pit), kept by tools/meshy_kit/install.py. RoomExits.build_vertical_door() lays the lid of a way drawn as a
head over that mouth, on the ruin's rim and turned with it (WayModel.mouth()); a space's stairwell model keeps the land laying
(Placement.lay_on_land()). facts.json way.lid.
Validation: catacomb_entrance_smoke alone on the test machine: ok (166 checks; each ruin's lid covers its mouth and lies on its rim in
3965, 5640, 18242, 5808, 101155, 10972, 13189); tests/test_way_head_mouths.py; off-screen pictures of 10972: the lid inside the ruin
over its pit (<storage>/lids1219/shots/10972-close.png, 10972-west.png).
Next action: land; then a look at 10972.
Blockers / unverified: in these pictures the lid is a grey slab, where the user saw foliage (the lid record's look, unchanged); 13612's
lid over a space's stairwell model is not changed.

Capture rooms: 10972, 3965

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 00

- reviewer: Stabilize evidence review, Sonnet worker list 00
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: catacomb_entrance_smoke, test_way_head_mouths.py
- source: storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
