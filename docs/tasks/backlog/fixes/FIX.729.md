---
id: "FIX.729"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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
