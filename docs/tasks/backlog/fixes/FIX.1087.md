---
id: "FIX.1087"
kind: "fix"
status: "needs-verification"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Inside 11532 and 114395 (lid taken off) no trapdoor plank stands over the walls at the stair's top"}
topic_plan: "self"
fast_check: "tests/lid_seat_smoke.gd"
deep_check: "town_sides_smoke alone"
landed: "963421b4cc54 2026-12-19"
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 00", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["lid_seat_smoke"], "source": "storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "963421b4cc54 2026-12-19", "topic": {}, "recorded_by": "unregistered"}
stage: "live"
stage_note: "Missing to close: the builder's name, to know the review is independent (ticket_review.py attribute FIX.1087 --session=NAME)"
implementers: ["session of commit 963421b4cc, name not recorded"]
---

# FIX.1087 — A squeezed house's lid floats over its walls: MapRoof.fit() lifts it to clear the up way, which climbs a full storey (3917, 11532, 114395, 3898, 113256)
## Goal and scope

town_sides_smoke (map tier) is red on main 02b8384cac, run alone on the test machine 2026-12-11 and on the edit machine's b7 retest
(8b33bca5bd), verbatim:

- `Every town lid sits on its walls and over its rooms (5 do not): 114395 Guards' Office x0.71 ... gap 2.34 base 6.49 walls 4.14`,
  `3898 The Guild of Warriors x0.71 ... gap 2.51 base 6.66`, `3917 The Entrance of the Library x0.71 ... gap 2.51 base 6.66`,
  `11532 The Thirsty Ranger's Inn x0.71 ... gap 2.51 base 6.66`, `113256 General [space:cafe-francais] x0.75 ... gap 1.75 base 6.15 walls 4.40`.

A house the layout squeezes (lid y scale 0.707) has its bake-drawn walls at 2.93 room units (4.14 in the lid's units), but its lid
stands at 6.49-6.66. Owned path: src/runtime/rooms/map_roof.gd fit() (fact roof.numbers, owner map_roof.gd), and whatever decides
how high a squeezed house's up way climbs (the way's anchor, WayBuilder, from the bake's ways).

Fact and owner: roof.numbers (owner src/runtime/rooms/map_roof.gd); the up way's height is the ways' (not looked up yet).

## Acceptance

- Every town lid sits on its own walls (town_sides_smoke "Every town lid sits on its walls and over its rooms" at 0, no room
  list), and no up way pokes through a lid.

## Validation

town_sides_smoke by name, alone (map tier); buildings_smoke and lid_height_map_smoke stay as they are; tools/quick_gate.sh.

## Decisions and evidence

- Probe on main 02b8384cac (a scratch script reading each lid's fit inputs; log <storage>/jobs/b7r-probe3.log): no wall
  shell mesh is measured in these rooms (the bake draws the walls; RoomBuild.side() `top` 2.93). The lid is lifted by fit()'s
  Ground/Ascent term: the room's up way reaches 4.60 room units (3917, 11532) and 4.48 (114395), i.e. 6.51 / 6.34 in the lid's
  units, so the base 6.66 / 6.49 over walls 4.14. 3898 and 113256 not probed; the same numbers suggest the same class.
- Not FIX.710 (lids of a building with rooms at different heights: MapBuildings.by_height(), fixed; lid_height_map_smoke at 0),
  though FIX.1019's record calls these four "FIX.710's class". FIX.1019 noted the red on main before its branch.
- Design call, not a client one-liner: the squeezed house keeps a full storey's climb to the room above while its walls are
  lowered with its scale. Options: the up way scaled with the squeezed walls; the walls (and lid) of a house with an up way not
  lowered below the way; or the way passing through the lid into the room above (as an indoor stair does). Which one is the
  layout/ways owners' choice.

- Decision (the Bug Fixes session's call, 2026-12-11, for the user to see): a room drawn smaller than its cell draws its way up or down
  at its scale, as it draws everything else. Its walls (the bake's side stage lays a small room's pieces at its scale), its lid
  (LidPlacement: y scale = its rooms' MapLayout.scale_of), its props (LocalSpaceRoot.unstretch_by), its figures (PlayScale) and the
  walker's climb (MapWindow.in_room scales y by drawn_scale) were all at that scale; the drawn way was the one exception. One owner of
  the drawn scale (MapLayout.room_scale, MapRoomView.wall_scale); the way's well takes it through WayShape.frame() (a way over the
  ground, on the land, keeps 1). The roof still reads its walls (MapRoof.fit() unchanged), and the way fits under it as in a full-size
  house (4.6 x 0.707 = 3.25 room units = 4.6 lid units; lid 0.6 over the walls, as everywhere). Rejected: raising a squeezed house's
  walls to a full storey (a bake change to every house with a way, and the lid's y scale a second owner); the way through the lid
  (the brief: the way up must fit under the lid).
- Revised 2026-12-11 (coordinator, after stairs_smoke went red on the scaled well: "a way's run always meets its far end's foot. Only
  its width and footprint in the room may take the room's scale, and the lid fit must still hold"): WayShape.frame() has no y scale
  again (the run reaches the far end's foot); the lid's owner MapRoof.fit() clears a room's way up at the room's drawn scale
  (tallest_in(Ascent) x MapRoomView.wall_scale): 1 for a full-size room (unchanged), and in a squeezed house the lid sits on its
  walls as in a full house while the way runs on through it to the room above.

## Handoff / resume

Updated: 2026-12-11 Europe/Riga
Commit: branch fix/release-map-shape
Implemented: MapRoomView.build_vertical_exit(): the well's transform is WayShape.frame(direction, anchor, way_scale()); way_scale() is the
room's wall_scale for a room way, 1 for a way over the ground.
Validation: town_sides_smoke alone on the branch: PASS, lids off their walls 0 of 347 (the run log in storage).
Next action: none.
Blockers / unverified: no picture of a squeezed house's stair; the up way of 3898 and 113256 not probed, the test shows them seated.

## Acceptance 2026-12-16: broken

The user's words (tools/accept.py, 2026-12-16-1743.json):

> Well, added a new ticket just now. The lids do not quite float, but the solution seems to be a strange square plank

## Fix 2026-12-19 (Laptop stabilization)

Updated: 2026-12-19 Europe/Riga
Commit: branch claude/fix-1087-1092-way-lids-ddc0c6 @ 963421b4cc
The user's new ticket: FIX.1194 (filed 2026-12-16 by the Stabilization session from the user's words, this verdict among them; its
lid seat landed 2026-12-17), and MAPEDIT.1454 (118157, "This is getting ridiculous"), the user's own ticket that day.
Cause: on main the five houses are full size (scale 1.0) and their lids sit on their walls (lid 4.15 on walls 4.15, probed with
FIX.1194's roof.seat). The square plank left is the way up's trapdoor at the stair's top (11532 grate, 114395 trapdoor: leaf at
4.43-4.53, over walls at 4.15). It lies in the floor of the room above, under the house's lid, but stayed drawn when the lid is taken
off while the body is inside (MapRoof.take_off()), so it stood over the walls' top (FIX.1194's verifier picture 11532-close).
Implemented: a way up's lid is shown only with the cover over its room: WindowRoofs.follow_way_lids(), called wherever a lid is taken off
or put back (WindowRoofs.update_roofs(), LocalSpaceRoot.update_lids()); a lid that keeps while inside keeps its trapdoor. facts.json way.lid.
Validation: tests/lid_seat_smoke.gd on the test machine: ok (13 checks; the new check that the trapdoor goes and comes with the lid);
off-screen picture of 11532 from inside: no plank at the stair's top (<storage>/lids1219/shots/11532-close.png).
Next action: land; then a look inside 11532 and 114395.
Blockers / unverified: the stair itself still rises 0.45 over the walls' top while the lid is off (the room above's floor is a full
storey up, the coordinator's 2026-12-11 rule); the lid gone while inside is FEAT.293's choice (FIX.1194).

Capture rooms: 11532, 114395

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 00

- reviewer: Stabilize evidence review, Sonnet worker list 00
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: lid_seat_smoke
- source: storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
