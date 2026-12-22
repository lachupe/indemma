---
id: "FIX.512"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
covered_by: "FIX.794"
superseded_by: "FIX.794"
closed: "2026-12-12"
---

# FIX.512 — Doors and exits: census of every way, every class fixed at its source
## Goal and scope

The user, 2026-11-14: "There are some really annoying tickets. Doors! Missing exits!" and on MAPEDIT.707 (5579, "there got to be a GATE to
the west"): "NOT SOLVED! This is a general and overall issue. Shitload of doors are affected by this. RESEARCH! ALL CASES!"

Every way of the map, MUME's truth (the MMapper XML: exits, DOOR, HIDDEN, door names; the readings' exit kinds) held against what the bake
decided the client draws (data/world/edges.json.gz: edge kind, each face's door record and leaf; side_pieces.bin's header), one census
(tools/doors_census.py, re-runnable, about 2 s), each class fixed at its source with a rule test and the census ratchet
(tests/test_doors_census.py, tests/doors_census_ratchet.json).

Linked: MAPEDIT.707 (5579), MAPEDIT.709 (34062), MAPEDIT.620 (116953), MAPEDIT.632 (117145), MAPEDIT.636 (117538), MAPEDIT.642 (117954),
MAPEDIT.614 (102570); from the 18:09 acceptance MAPEDIT.630 (117303), 677 (118019), 690 (5245), 641 (117289), 624 (117226), FIX.492
(15257 north); filed 2026-11-14 evening MAPEDIT.728, 732-735, 740-751 (the Old Castle 5048/5096/5098, the Hollow Ridge stair 5424-5426, the
stoor village 5427, 5441-5445, 5213, 117141).

## Acceptance

- A door the words or its name read as one anyone sees (a gate, bars, a grate, a portcullis) hangs as that door on every face, found or not,
  never as a hidden door's slab, rock face, boulder or thicket: HIDDEN decides discovery, never the look (FIX.475's rule, for every such door).
- A door with no name in a built wall, HIDDEN or not, hangs as the wall's ordinary door once shown (Discovery on: not until found); a slab
  flush with the wall only where the name says a piece of the wall (decided by Fable, 2026-11-14).
- The census's classes only fall (tests/doors_census_ratchet.json).

## Validation

tests/door_look_smoke.gd (the rule over 192 made-up faces), tests/test_doors_census.py (the census rule and the ratchet), tools/quick_gate.sh
(plain), tools/handover_check.sh, tests/test_file_sizes.py. Needs the release bake from the godot stage (edges: bake/steps/bake_edges.gd
writes the door records) to show.

## Decisions and evidence

Census on main a0d8bb75d's release (2026-11-14, `python3 tools/doors_census.py`), 85,406 exit faces, 5,541 with a door:

| class | faces | what |
|---|---|---|
| a_read_hidden | 76 | a gate, bars or a portcullis the words name, drawn as a hidden door's look (60 a slab flush with a kit wall: "a nameless secret in a wall is a piece of it" won over the reading; 4 a thicket, 5 a boulder: the land's or a cave arch's look won; the rest a found secret's rock face) |
| a_secret_slab | 528 | a door with no name on either face shown as a slab flush with its wall (524 HIDDEN): the wall reads unbroken over the way out (MAPEDIT.732-734: 5096 east, 5098 north) |
| a_read_lid | 11 | the same over a way up or down: a grate the words name, a plank lid (no lid of bars yet) |
| a_no_leaf | 13 | a DOOR way up or down with no door record (water ways down, ways keyed to a room not across: 5835 down "crack", 15605 up, 60847 up ...) |
| a_not_a_way | 8 | a DOOR exit to the room across whose edge is open floor or void (4599 south, 5799 south, 98603 west, 109276 east ...) |
| c_exit_closed | 2 | an exit to the room across on a closed edge (5801 south, 99544 west: both lead to the room itself) |
| d_open_no_exit | 0 | a side with no exit drawn walkable, by the bake's own measure (FIX.496) |
| d_soft_closed | 5439 | a closed world side whose only closing along a span of 0.9 or more is soft heaps (mounds of a bank, gully or ditch; scree; small stones; tufts): every "still open" report of the world falls here (117303 south 4.3, 118019 east 15.1, 5245 south 15.1, 117289 north 13.9, 117538 south 4.2, 117226 north 15.1, 117141 west 15.1); an upper bound (a side the land's steep face closes counts too) |
| e_way_in_bare | 16 | a Portal's way in with no Portal record on the edge (797 north, 8180 east, 105752 south ...): one-way ways into a space |
| b_sunk | - | sunk or floating doors and arches: measured on built rooms (tests/entrances_smoke.gd), not by the table |

The reported cases: MAPEDIT.707's 5579 west (and 5567 east) are a_read_hidden ("read portcullis, shown slab"). Root cause:
src/shared/rooms/door_look.gd leaf_of(): family_in_wall() made every nameless secret in a kit wall a slab before the reading was asked, and
read_leaf() dropped the reading of every secret and every face with a land look; found_of() spared only the family "gate" (FIX.475).
Fixed by DoorLook.seen_leaf() (SEEN_FAMILIES), asked before every other leaf rule; the old portcullis-by-name checks and read_leaf()'s gate
branches are gone (one path).

a_secret_slab's cause: the same leaf_of(): family_in_wall() gave "wall" (a slab) to every nameless secret in a kit wall, and found_of() gave
a found secret in a worked kit wall the found leaf "stonedoor" (a slab). Decided by Fable, 2026-11-14 (option B): the wall kit's ordinary
door once shown, HIDDEN deciding discovery only; a slab only by a wall-piece name. Both rules are removed. Left for later (Fable's limits):
one-sided secrets (shown_face) and seamless doors still hang a slab; bake/side_frame.py entrance_look() and bake/side_kits.py kit_look()
still write found_leaf "stonedoor" into side_pieces.bin's entrance rows when the door record has none (the client reads the door record's,
so nothing shows it).

d_soft_closed's cause: bake/side_census.py closing() counts every piece of h + cap >= CLOSE_H as closing, whatever it is: a mound (the
`bank`, `gully`, `ditch` courses of bake/side_pieces.py SPEC, h 0.6-1.2) and scree (h 0.6-1.4) close a side in the bake's census and
are walked over in the game; a dry-stone wall's ditch stretch (117303, 117538) is mounds. The fix: soft meshes never close in closing(),
and close_side() lays a barrier kind where only soft ones stand (bake, from the side pieces stage). Not done here.

MAPEDIT.620 (116953 crack), 632, 636, 642, 709 are not table classes: the table has a door (boulder) at 116953 west and closed rock sides
round 117954, 117538 south closed; what the user sees there is decided after the table (portal mouths: FIX.506; built geometry). They need
the built rooms looked at (captures), the next step.

## The user's rules (chat, 2026-11-14 about 19:20; over any Fable call)

1. d_soft_closed: "if an exit is completely untraversable, [an open look] is not allowed." A side with no exit reads and is closed: soft heaps
   (mounds, scree, small stones, tufts, rubble) never close it; a hard closer CLOSE_H tall (rock, wall, cliff, the land's own steep face)
   along the whole span. The one soft or narrowing case kept: a hall narrowing into the next room's tunnel. To 0 apart from that, at the
   source (bake/side_census.py closing(): soft meshes never close; bake/side_pieces.py close_side()/SPEC: a hard kind where only soft
   stands), with the ratchet.
2. Doors: capture more door names (widen NAME_FAMILIES / KIND_FAMILIES and the MATERIAL_DOOR words so real doors are recognised). Hidden
   doors are fine; NOT fine: "the door being still covered by the wall -- there is both wall and door". A door always replaces the wall at
   its doorway: the bake's whole secret wall (bake/side_compose.py:1014-1019, bake/side_kits.py:502 and 567, bake/side_bodies.py:414)
   keyed on the leaf, never a wall and a door at one face. A census class "wall and door at one face" at 0.

## Wall and door (fix/doors-wall-and-door, 2026-11-14)

- Bake: a secret's kit wall runs whole only under a leaf of the wall (slab, furniture, cloth, inlay, rockdoor: bake/side_frame.py WALL_LEAVES,
  whole_of(), runs_whole()); every other leaf gets the kit's doorway and its entrance row (side_kits.modules()/door_mesh()/kit_look(),
  side_bodies.entrances_of(), side_refit). A land course runs whole over a secret except under a built door (DOOR_LEAVES). A secret in a
  doorway keeps only its door's own found_leaf (no default stonedoor).
- Client: while Discovery mode has not shown such a secret (DiscoveryPolicy.secret_unknown(), never with the mode off), a whole wall module
  of the side's kit covers the doorway on both faces, no hint (FaceCover.secret_wall(); decided by Fable, 2026-11-14, option B: "a filled
  arch marks every secret door on sight"); found, the door hangs in the doorway.
- Census: a_wall_and_door (a door leaf on a way's face whose wall is laid whole: 212 on main, 0 in the preview) and a_door_no_leaf (a DOOR
  exit on a side with no leafed record: 39 on main, 4 in the preview; the user's log "DoorLeafDispatch: the door on side 3 has no baked
  leaf"). Cause of the latter: DOOR exits to no room (UNMAPPED) or back into their own room got no door record (EdgeWays.door()); now
  EdgeWays._door_unmapped() reads them from the face alone (its one-way far-face step and self exits came after the preview).
- Door names widened from adra.xml's own (76 of 120 unread names left, 101 faces, mostly "...door" compounds that are built doors already):
  NAME_FAMILIES (cage, iron lock, oaken/stone arch, water/castle gate, tent flap), KIND_FAMILIES (tent_flap, hole_in_fence), MATERIAL_DOOR
  (wooden), GROWTH_DOOR (fungi, stalks, bole, deadwood, algae ...), ROCK_DOOR (hole, tunnel, passage, ice, debris, bones ...), HEAP_NAMES.
- Preview (edges,sides) census: a_read_hidden 76 -> 0, a_secret_slab 528 -> 5 (seamless NEED_KEY doors 5132/5134, 17180/17181, 119251),
  a_wall_and_door 212 -> 0, a_door_no_leaf 39 -> 4, a_not_a_way 8 -> 6, d_soft_closed 5439 -> 5425. Captures in
  storage/tmp/preview-indemma-doorwall/capture: 5096 east and 5098 north show the wall's door in a doorway; 5579 west's inside face is a
  hand way-in model's side (portal look "model", entrance_model castle): the room hangs no leaf there, the model holds it: the portcullis
  reads (record leaf portcullis) but shows only on the model (follow-up); 5048 (MAPEDIT.728): a gate standing free on the floor with no wall
  beside it, not a wall-and-door case (follow-up: its own class).
- Left: doors on void or closed edges (about 20 faces: 102678 west, 117700 west ...) stand on a whole wall: the a_not_a_way family, a ticket.

## Handoff / resume

Updated: 2026-11-14 CET (wall and door)
Commit: fix/doors-wall-and-door (see the branch head)
Implemented: tools/doors_census.py, tests/test_doors_census.py, tests/doors_census_ratchet.json, DoorLook.seen_leaf() and its rule rows in
tests/door_look_smoke.gd
Validation: pending (quick_gate plain, handover_check, test_file_sizes)
Gate state (wall and door, paused 2026-11-14): NOT RUN (paused by the coordinator for the token budget). Next: quick_gate plain, handover_check, test_file_sizes; test_doors_census Ratchet is red against main data until the release bake (rows lowered to the preview); re-bake edges to prove a_door_no_leaf 0 and a_read_lid 11; GDScript of EdgeWays._door_unmapped() and FaceCover.secret_wall() not yet run in Godot.
Next action (fresh workers, one branch each): fix/doors-wall-and-door (rule 2, with the a_secret_slab and a_read_hidden code here), fix/doors-soft-sides (rule 1); then the d_soft_closed bake fix (bake/side_census.py closing(), bake/side_pieces.py close_side()); captures of 34062 east, 117538 south, 117954 north, 117145 west/east to class the geometry cases (b, c, d as seen)
Blockers / unverified: NOT LANDABLE ALONE. The bake lays a secret's kit wall whole, with no doorway (D4: bake/side_compose.py:1014-1019
state "secret", bake/side_kits.py:502 and 567, bake/side_bodies.py:414), because the leaf used to be a slab flush with it. With
seen_leaf() and no default slab, a kit-walled secret (60 of a_read_hidden, most of a_secret_slab) would hang a portcullis or a kit door on
a whole wall. Next: the bake keys the whole wall on the leaf (only slab, furniture, cloth stay whole; a door leaf gets the kit doorway),
and the client hangs the slab in that doorway while a secret is not found with Discovery on (design call for Fable: the arch round it hints
at the door). Land both together, then a preview bake and captures of 5579 west, 5096 east, 5098 north.

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The planned room 524 (HIDDEN) is an open wood with no door in view, nothing to hold against the doors complaint; the record says NOT LANDABLE ALONE, gate not run.

Look at: capture 5579 west gate, 34062 east, 117538 south, 117954 north, 117145

Pictures:
- <storage>/ticket-shots/2026-11-15-0955/FIX.512/524-play-north.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.512/524-play-south.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.512/524-overview.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.512/524-close.png

Capture rooms: 5579, 34062, 116953

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): main commit db44e483c: FIX.512: gate fixes: FaceCover reads the catalogue through room_build,; BUT stage_note:
- the branch field was: fix/doors-wall-and-door@4cd01f2dd

## Covered by FIX.794 (2026-12-02)

This defect is one case of root-cause ticket FIX.794, which removes it at its source (one owner per fact, ADR 0212). The work is
done there, not here. This record stays open as a case FIX.794's proof must cover: when FIX.794 lands, check this record's
acceptance on its rooms and close or reopen it with that evidence. (Fable's plan of 2026-12-02, section 1, checked against the record.)

## Superseded 2026-12-11 by FIX.794

The census of every way is the root-cause ticket FIX.794. Closed 2026-12-11 in the Track C triage: duplicate of FIX.794.
