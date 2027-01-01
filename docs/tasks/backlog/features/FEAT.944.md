---
id: "FEAT.944"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "House Kit New"
verification: {"scenario": "Every row that no longer fits the world is refused; beside a whole house every roofed room keeps a wall of its own owner, and every stored house stays byte-identical", "visual": "21422 is seen from the street, inside and above with its holes, and its neighbours stand as before"}
topic_plan: "self"
fast_check: "tests/test_shared_place.py, tests/test_open_roof.py, tests/test_whole_houses.py"
deep_check: "tests/whole_house_smoke.gd, tests/old_kit_smoke.gd and tests/roofless_ceiling_smoke.gd on a shipped world, and views of 21422 from the street, inside and above"
track: "House kit"
implementers: ["House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192"]
stage: "in-progress"
branch: "feat/shared-side-walls-0101"
worktree: "mume3d-hk-forms"
assignment: {"session": "b5bb35e7-977c-51c0-8307-92df59a21192", "name": "House Kit New", "machine": "archalpha", "worktree": "mume3d-hk-forms", "branch": "feat/shared-side-walls-0101", "started": "2027-01-01T17:35:11Z"}
---

# FEAT.944 — Whole houses inside a place they share with others, first the small house 21422

## Goal and scope

Request: the user, 2027-01-01, relayed by the House Kit Rivendell session: "Have the Arch House Kit workers expand the generator while you design the regional styles and building blocks." On the whole effort: "Goal of the house kit was to replace city kit. All types of it."
The architect (House Kit Rivendell, 2027-01-01, board message d9e254d1ede0), exact words: "Yes on all three. Keep threshold and walk aligned on smaller rural plots. Preserve street frontage in town, shop signs and elven coverings. Start 21422 proof. I supply design, you implement forms. 21422 east door keep leaf, low weathered timber, worn grey-brown, broken ceiling with actual holes, dirt floor and worn hunting tools on walls. Preserve existing opening count. Hold if damage unsupported."
The rule for a side shared with a neighbour's house, accepted by the architect: "each house draws its own wall and the neighbour never loses his. The new house stands either FLUSH (no window, no eave or verge over the line) or CLEAR of the line (smaller body, with its own eave inside its plot)."
Outcome: one hand row a building lets a whole house stand in a place with other houses; the first is 21422, and the walls of shared sides are ready for the next.
Not part of it: houses of several rooms or storeys, shop signs, elven singles, further houses, and a bake. Form fields are FEAT.941.

Fact and owner: house.shared_place_house, `tools/house_lab/shared_place.py:buildings`

## Acceptance

- 21422: east door keeps its leaf; low weathered timber, worn grey-brown; a broken ceiling with actual holes, seen from inside and from above; a dirt floor; the opening count stays that of the house it replaces.
- 21422: worn hunting tools on the walls. OPEN: no model fits, and another prop needs a hand line and a bake.
- A row that no longer fits the world, or names a room a tower, roof crown, Beorn or shack crown draws, is refused by room and reason.
- Nothing of a house passes the line to a neighbour; over a street hangs no more than a free wall and its eave.
- On a side shared with a house that is no whole house, each roofed room has one wall from its own owner: none is lost, none doubled, and none of an unknown house is shown.
- Every other stored house is byte-identical, and sides without a whole house are drawn as before.

## Validation

Fast check: tests/test_shared_place.py, tests/test_open_roof.py, tests/test_whole_houses.py.

Deep check: tests/whole_house_smoke.gd, tests/old_kit_smoke.gd, tests/roofless_ceiling_smoke.gd, tests/room_shade_smoke.gd, tests/ceilings_smoke.gd on a shipped world.

Capture rooms: 21422 21423 21421 21426
