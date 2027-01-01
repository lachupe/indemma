---
id: "FIX.2473"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
fast_check: "tests/test_side_small.py"
deep_check: "legend_home_smoke, then the landing gate"
implementers: ["House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192"]
verification: {"visual": "After the bake the ten named Fornost sides show one wall and one door, and the three gardens show their fence or hedge to the street"}
topic_plan: "self"
landed: "e393b5647dac 2027-01-01"
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.2473 — Fornost: a home on the street line stands behind a second stone wall, and gardens show house walls to the street
## Goal and scope

Request: the user's rule for closed sides, as quoted in the lead's brief of 2026-12-31: "There should be either fence, palisade or city wall - some humaine side"; and his goal "eradicate city kits". The lead's follow-up of the same day to MAPEDIT.1832 asks for both parts below.
Outcome: (A) where a home on a plot of its own closes the street's face whole, its own wall and door stand there and no stone screen with a second gate is laid before it. (B) A legend garden with no building shows on its street side what that side says (fence, hedge), not house walls. Not in it: Blue Mountains 84 north (see below).
Depends on: none
Constraints: no side opens; the way and the home's door stay; the files of FIX.2463 are not touched, and this rule does not need them.

Fact and owner: `house.legend_garden` (garden part); the street face: `legend_house_face()` and `plot_faces()` in `bake/side_pieces/side_small.py`

## Acceptance

- Ten sides of Fornost show one wall and one door, the home's: 3852 N, 3897 N, 102570 N, 102573 N, 104206 E, 104228 W, 108501 N, 108501 W, 108502 N, 108503 N.
- No other side of Fornost, the Blue Mountains, Bree, Tharbad, the Grey Havens or Rivendell changes.
- The gardens 102594, 102596 and 108508 show no house wall on their street side: 102594 and 102596 the small fence the lane names, 108508 (its street side is the west one) a hedge beside its way.

## Validation

Python: `tests/test_side_small.py` (class LegendHouse). Godot: `legend_home_smoke` (new check: no garden wall on the street side). After the bake: a picture of each side named above.

Capture rooms: 3852, 3897, 102570, 102573, 104206, 104207, 104228, 108501, 108502, 108503, 102594, 102596, 108508

## Decisions and evidence

- Measured by laying the six towns and their roads in memory before and after: exactly the ten sides change.
- `garden_house` in `src/runtime/rooms/legend_house.gd` serves exactly the three gardens in the whole world.
- 104206 east (home 116492): the side is half a cell, so its way and the middle of the home's wall are 4 units apart. The home now has a stored design with its door at the way; the layout is unchanged. In the whole world no other design changes. The old design file stays until a bake no longer names it.
- The rule asks for the same floor, a face within the wall of the home's cell, and the design's open door at the middle of the face.
- Blue Mountains 84 north (home 97413) is not a plot home; it draws a kit house, as 131 others do. A rule for those is a separate change.

## Handoff / resume

Updated: 2026-12-31
Commit: e393b5647d on fix/plot-home-face-1231
Implemented: both parts, tests and docs
Validation: tests/test_side_small.py and its neighbours pass; the wider side tests fail in the same places as on the same base without this change (mostly model files missing in worktrees). No landing gate, no Godot, no bake, no picture
Next action: gate with legend_home_smoke, review, then the bake and pictures
Blockers / unverified: all of the GDScript is unrun; the inside of the home's west wall behind 104206 is not looked at (`HouseKitCrown.ground_frame()` compares the way with the home's own side, whose middle is 4 units away, so the timber frame of the plan may be missing there)

## Note 2026-12-31

Not ready to land yet: review first, then the shared city bake with MAPEDIT.1832/1833.

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
