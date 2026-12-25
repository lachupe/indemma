---
id: "FIX.729"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.729 — 118889: its side passage sits behind a rock overhang since the s1129q shell changes (B1/B2/FIX.655)
## Goal and scope

Seen on the laptop's s1129q check (sheet storage tmp shots-s1129q/cmp/fix537-118889-eyes.png and -orbit.png, before f7930e849 vs after
cd7275f72): standing in 118889 the side passage that opened at eye height on the left now lies behind a low rock overhang; the opening
is hidden from the room. Not BM's FIX.537 (smooth cave floors lay no rock): it came with the cave shell changes of that package (B1 cut
ends and lids, B2 owner rule, FIX.655). Block B1 (docs/tasks/blocks/BLOCKS.md): a way's opening in the shell is cut to the way's own
height; no lid or rim may hang over a side passage's mouth.

## Acceptance

- In 118889 the side passage's mouth is open from floor to the way's height; no rock overhang in front of it.
- The cave shell census (tools/cave_shell_census.py) class for a way's mouth under a lid finds it (detector first), and counts the class map-wide.

## Validation

cave_shell_census on a baked world; a look at 118889 (eyes).

Named checks: tests/test_cave_shell_census.py asserts that no way's mouth stands under a lid or overhang, map-wide.

## Decisions and evidence

Routed to Caves by BM via the Coordinator, 2026-11-30. BM's FIX.537 fix touches the shell in the same package: check for clashes.

Caves worker, 2026-11-30 (branch caves/b1-mouth-overhang). Finding (measured): the cave shell code did not change. The s1129q map edits moved
118892 one cell south so it now touches 118889, and rooms.load() routed the link between two adjacent rooms as an L: (6184,-1960) -> (6176,-1960) ->
(6176,-1944) -> (6176,-1936); its mouth at (6176,-1944) sat about 26 degrees off the room's middle line, behind the room's own hollow edge (a rock
face about 4 high at y -1950), so from 118889's middle the passage was hidden. (The edge also has a cavekit/gate doorway; left alone.)
Decision (caves session, option 1): fix at the source in the link builder. A way between two adjacent shell rooms runs straight from each room's
middle to the middle of their shared side (rooms.walking_path()), not an L with a leg along the room's middle line; rooms that are not adjacent keep
their routing. One rule, the L leg deleted.
Result on copies of the shell stage (602 frames, no shipped world touched): of 5,984 horizontal way mouths, hidden from their room's middle (eye 1.7
over the floor) 18 -> 13, none newly hidden; 118889 N is visible; 30 of 2,606 links changed shape, in 11 frames. Census: way_uncut 26 -> 23,
stray_shard 499 -> 497, exit_uncut 41 -> 39 (census line now the straight one), open_edge 235 -> 237 and rim_step 415 -> 416 (rock re-smoothed beside
the changed carves), the rest equal.

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: the shots of 118889 look down on the cave shell from above with the lid off, so the side passage's mouth and any overhang at eye height cannot be judged.

Look at: an eye-level view standing in 118889 toward the side passage on the left: is the opening cut to the way's height with no rock lid hanging over it

Pictures:

## Capture

Capture rooms: 118889
Look from the south from inside the room at the side passage.
## State 2026-12-17 (old-bugs batch 12): the rule is on main and the census is clean; an eye-level picture wanted

- The rule is on main: bake/cave_shell/rooms.py walking_path() and way_leg(): a way between two adjacent shell rooms runs
  straight from each room's middle to where it crosses the shared side, no L leg. Rule test: tests/test_cave_shell.py
  test_a_way_between_adjacent_rooms_runs_straight_through_the_middle_of_their_shared_side.
- The detector for a mouth hidden from its room is the census class way_uncut (bake/tools/cave_shell_census.py: the way's
  walking line at eye height meets the shell's wall before its opening), counted map-wide.
- The census on the shipped world of 2026-12-17 (602 frames, 3745 shell rooms): way_uncut 15 rooms map-wide. 118889
  Expansive Cavern and 118892 Troll Home (118889's north way; the Troll Caves, storey -1) are in no way class (way_uncut,
  exit_uncut, way_covered, frame_gap, way_out_rock); both are only in rim_step (2 steps, worst 2.91 and 2.95), which could
  be a rock lip near the mouth.
- Picture wanted (today's main): standing in 118889 at the eyes camera looking north toward 118892, noon; and one low orbit
  from the south of 118889 toward the same mouth. Judge: the opening open from the floor to the way's height, no rock
  hanging over it.

## Note 2026-12-24

Pictures of main 4dcbcb31f4 looked at 2026-12-24 (storage/rented/results/pictures-bugfixing-c-1224-1224-031912-526599/pics/r118889-eyes.png, r118889-low.png). At eye height the north mouth stands open from the floor to its full height, its closed wooden door in it (the doors were shut for the picture); no rock lid or overhang hangs before it. Passed.

## Note 2026-12-24

Left to close: one independent review of what landed (rooms.py walking_path(), way_leg(); check tests/test_cave_shell.py), to go with the review of tonight's landed tickets after the bake.

## Sweep 2026-12-24

Fixed on main: the pictures of 2026-12-24 passed, and an independent reading of walking_path() and way_leg() in bake/cave_shell/rooms.py found no defect (tests.test_cave_shell, 80 tests OK). <storage>/topics/bugfixing-1223/sweep-oldest-50.md

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
