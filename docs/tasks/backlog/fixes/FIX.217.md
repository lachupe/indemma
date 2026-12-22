---
id: "FIX.217"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.217"
owner: "unassigned"
closed: "2026-10-16"
---

# FIX.217 — Ice Mound (60221): the way down (a door, to 60222) is not drawn; ways down not seen elsewhere (110683)
## Goal and scope

The user, 2026-10-15, in the game at Ice Mound (60221, mume:9049025, the chasm of Unqalome), screenshot: "Whats up
with the exit down?" The room shows a paved strip in dark rock; its exits are west and [down]: the way down to 60222
is a DOOR, SPECIAL exit, and nothing is drawn for it (no opening, hatch, crack in the ice or arrow). Its words: "The
trail comes to a sudden end at a mound of ice." Wanted: the way down visible (a door/opening in the ice mound, or
the game's down-door marker), and the mound of ice the words name. Check map-wide whether down (and up) exits with a
door are drawn at all; the Shallow Gulf (110683)'s plain way down showed no arrow either (MAPEDIT.6).

The Shallow Gulf (110683) belongs to MAPEDIT.6 (worker "wreck"), not to this record.

Owned paths: tools/found_gd/ways/room_ways.gd (`wall_depths()`), src/world/map_elevation.gd (`face_depth()`,
the cliff's reach constants), src/map/terrain_facts.gd (`land_face_depth()`), src/runtime/rooms/map_room_view.gd (the constants it now takes from
MapElevation), data/overlays/spaces.json (`mume:9049025`), data/props/rules.json (`ice_mound`).

## Acceptance

- At Ice Mound (60221) the way down shows: its hatch and ↓ at the trail's end, before a mound of ice against the east
  cliff (the user's eye).
- No way up or down placed by the rules stands under the rock of a face (a cliff to the room beside, or to the land):
  RoomWays.wall_depths() keeps the corner places clear of the rock as far as it reaches.

## Validation

tests/orcish_set_smoke.gd and props_smoke (the kit), way_placement_smoke, facing_ways_smoke, cliff_face_smoke,
seat_vertical_smoke, doors_smoke, exit_marks_smoke, stairs_smoke; one tools/quick_gate.sh. The census probe (below).
The user's look at 60221.

## Decisions and evidence

- **Why nothing showed.** The way was built (a trapdoor with its hatch, the rule for an unnamed door indoors), placed
  by default in the north-west corner ([-7.0, 6.9]), under the foot of the cliff up to Chasm Trail (60218, 15.3
  higher) on the north side; the room's east side is a cliff 18.4 high as well. RoomWays.wall_depths(), which keeps
  a way's corner place clear of the walls, knew only the side's boundary kind, and a face side is kind "none" (0.3).
  The cliff's foot reaches up to 4.0 into the lower room (MapRoomView.build_cliff(): CLIFF_REACH), a cliff against
  the land up to 5.0 (TerrainFacts.CLIFF_TOE), and the upper room loses up to 4 to the cliff's shoulder or cut.
- **The general fix** (adviser: opus, consulted first; it recommended this seam over moving ways in placed_ways() or
  notching the cliff round them): `wall_depths()` takes, per side, the larger of the wall's depth and
  `MapElevation.face_depth()`: for a face across to a room (MapElevation.across(): a face, not a ledge, a climb, a
  tree or under 2.56) CLIFF_REACH.z in the lower room and the shoulder (0.6 + a quarter of the gap, at most 4) in the
  upper, each with 0.3 more; for a face to the land with nobody across (`TerrainFacts.land_face_depth()`, steps_across()'s first
  branch on the layout it is given, so any thread), the toe (5.0) below and the cut (4.5) above; nothing in a
  miniature walked in place (no faces there) or for a built room on a plinth. The constants live in MapElevation and
  MapRoomView takes them from there, so the two cannot drift.
- **60221 by hand** (data/overlays/spaces.json `mume:9049025`, with its note and undo): the way down at the trail's
  end, [2.0, 0.0], facing 90 (its back to the east); a new kind `ice_mound` (by hand only) at [4.3, 0.0] heaped against
  the east cliff's foot: a Meshy model (kit mapedits-generated: a picture 3 credits, an edit of it 3, image-to-3D 15;
  an earlier picture with an opening in the mound, 3, was not used: it read as an igloo's door, and the built hatch
  keeps the game's door state), 6 long, sunk 0.15, dyed a cold grey-blue (`tint`) so that it is not the warm rock.
  The hatch keeps its trapdoor (not `way_models`, which would drop it).
- **Census** (a headless probe building every room with a way up or down; a way counts as buried where a face's rock,
  this room's or a neighbour's, stands over its stairwell above 0.4; storage/fix217-census/: way_probe.gd, the two
  JSON results and diff.py):
  - ways up/down WITH A DOOR (1,316): before 1,245 a way and its hatch, 63 a way on a side whose door is the way
    itself (by design), 3 the arrow alone (a tree's way down from a platform, by design), **5 buried** (60221, 6787
    Along a Sheer Rock Face, 8352 Small Hill, 6544 Near a Ramshackle Building, 20956 Rough Dolmen); after **3 buried**
    (6787: a lip against the land, which face_depth() does not read; 6544, 20956: a neighbour's cliff running past its
    cell's corner), 1,247 a way and its hatch.
  - all ways up/down (4,807): buried 35 -> 26 (10 cleared, 1 newly: 107803's climb, which faces its crag by design);
    111 ways moved. Most of the 26 left are climbs and flights placed `facing` their partner, which stand at the crag
    on purpose (the AABB measure counts them).
- **Not caused here, found red on main**: vertical_ways_smoke (4 Lorien pairs left the golden queue; the same with
  this fix switched off) and found_equivalence_smoke ("rules changed": map_buildings.gd and rule_settings.gd changed
  in 8bcba8d24 after found.json's last refresh).
- **Caused here, for the found writer**: seat_vertical_smoke, "the prepared ways equal each space's asked alone",
  fails for 5 spaces (compact:mume:1934357, cave:mume:3382251, patch:mume:12331381, cave:mume:3444974,
  cave:mume:8967704): found.json keeps their way spots as placed before the fix (FoundLayer.placed_holds() checks the
  cells, not the depths). The designated writer's refresh (tools/found_refresh.sh) after landing clears it; until then
  those five spaces are seated at the old spots.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
Proposed TODO / changelog text: <outcome, reason and remaining check>

### 2026-10-16 landing attempt (coordinator worker): NOT landed, blocked on found.json

Merged origin/main into the branch (branch `corpse-icemound`, committed; revision rows kept). found_refresh.sh refused with 1
UNEXPLAINED entry (placed cave:mume:3444974, explained by this fix's room_ways change); accepted it (accept --all, bake-input,
status fresh, committed). Gate with the 9 map tests: 7 green; red: seat_vertical_smoke ("the prepared ways equal each space's
asked alone": the same 5 spaces as above; the stored `placed.seat` of compact:mume:1934357, cave:mume:3382251,
patch:mume:12331381, cave:mume:3444974, cave:mume:8967704 is the pre-fix spot, and found's diff compares `was` (cells), not
the seat, so no refresh sees it) and way_placement_smoke (red on origin/main already: 8238 -> 8258 facing, MAPEDIT.36's
block). The only fix found is dropping `placed` from those 5 entries of found.json and re-running found, which is a hand edit of
found.json that the permission system refused to a worker. Needs the found writer: remove the 5 `placed` keys (or a
`found.gd` option that re-seats them), `found run`, accept, bake-input, status, commit, then land with seat_vertical_smoke
green. All else in this record and MAPEDIT.18 is done and gated.

Owned paths: `data/overlays/spaces.json` (two hand entries), `src/runtime/rooms/map_room_view.gd` (the way arrow's name),
`src/runtime/world/local_space_root.gd` (`quiet_labels()`), `src/runtime/app/walker.gd` (`paired_special()`),
`tests/door_ways_down_smoke.gd` (new), `tests/local_spaces_synthetic_smoke.gd`, `data/things/prop/ice-mound-hatch.json`.

## Acceptance

- Ice Mound (60221)'s way down is drawn where the trail ends, seen from the room and from the map camera at the
  steepest angle, and the step down to the Crypt Entrance (60222) and back is climbed.
- Every up or down exit to a room of the map has a way placed; no door up or down is its arrow alone at both ends.
- In a miniature, the arrow over a way up or down stays shown (the Shallow Gulf 110683's way down to the wreck).
- The chasm's accepted look is unchanged apart from the way down.

## Validation

`./run.sh --headless --script tests/door_ways_down_smoke.gd -- --map=/home/db/mume/adra.xml` (map tier), then
`tools/quick_gate.sh door_ways_down_smoke local_spaces_synthetic_smoke chasm_smoke`. Visual acceptance in the game
is still needed (first person at 60221, the map camera over the chasm floor, the Shallow Gulf).

## Decisions and evidence

Cause at the Ice Mound (headless probes, 2026-10-16): the way down was NOT dropped. RoomWays.derive() makes it a
trapdoor with its door (a door with no name, indoors), and RoomLayout.placed_ways() placed it by the `default` rule in
the far north-west corner ([-7.0, 6.9]): the Crypt Entrance stands straight under in the hand layout of the chasm
(pandora.json, FEAT.16 third design) but three storeys down, so the pair is not `stacked` (one storey) and has no
`facing` offset (same cell in plan). The ladder, frame, hatch and arrow were all built there, inside the south face of
Chasm Trail (60218, `Side3/Face/Rock`) that reaches over the room's north part: the lines of sight from the room's
middle, east and south to it all met that rock. The FEAT.16 steeper faces (2026-10-15) did not drop the way; the face
covering the corner is 60218's own.

Fix (hand, per the standing preference for hand fixes of single odd places): `data/overlays/spaces.json`
`mume:9049025` place `exit:down` at [4.0, -3.0] (east and south of the middle, the open floor where the trail ends) and
`mume:1450601` place `exit:up` at the same spot, so both ends of the one shaft stand over each other. Undo: drop the
two entries. The model a mound of ice with a hatch (the words: "The trail comes to a sudden end at a mound of ice")
does not exist: briefed as `data/things/prop/ice-mound-hatch.json` (Tripo P1 or Meshy; not generated, needs the user's
yes on the price). Once installed it can stand as the way's head (`way_models` with a `way_head` entry, as
ruined_catacomb_entrance).

Walking: Walker.step_way() refused every SPECIAL way, so the climb was not shown. New `Walker.paired_special()`: an up
or down way flagged SPECIAL whose far room leads straight back (neither RANDOM nor a fall) is climbed. On adra.xml the
only such pair is 60221/60222 (the other SPECIAL vertical exit, 115152 down, has no way back).

The Shallow Gulf (110683, MAPEDIT.6): its way down to the wreck is open water (kind `water`, nothing built, only the
arrow). 110683 is a room of the wreck's stack drawn as a miniature, and LocalSpaceRoot.quiet_labels() hid every label
of a miniature's room but the side exits' labels, the way arrow too (traced: map_window.make_room() ->
quiet_labels()). General cause, fixed: the arrow is named `WayArrow_<direction>` (MapRoomView.WAY_ARROW) and
quiet_labels() keeps it. Map-wide 5 ways of miniatures' rooms are shown by their arrow alone.

Map-wide census (door_ways_down_smoke, adra.xml, shipped layers): 4739 up or down exits to a room of the map, 1298
of them doors; every one has a way placed; no door is its arrow alone at both ends. Listed, not changed (drawn, by the
default corner): doors whose ends stand straight over each other more than a storey apart, Ice Mound's class:
37283 A Dark Road up <-> 37312 Small Plaza (Moria, 2 storeys, both ends) and 60205 Tight Cavern Pit down -> 60206
Rounded Tunnel (the chasm, 4 storeys). Their ends do not share a spot and their corners were not checked for
occluding faces; a rule placing such pairs together would be a follow-up if the user sees them hidden too.



## Handoff / resume

Updated: 2026-10-16 (CEST)
Commit: 02fdfae9d on branch `claude/fix-217-ice-mound` (worktree /home/db/mume/mume3d-fix217, cut from origin/main
8b8e662af); this handoff in the next commit.
Implemented: hand places for the Ice Mound's way down and the Crypt Entrance's way up (spaces.json); the way arrow
kept in miniatures (MapRoomView.WAY_ARROW, meta `way_arrow`, LocalSpaceRoot.quiet_labels()); Walker.paired_special();
tests/door_ways_down_smoke.gd (map tier); the ice mound briefed in data/things/prop/ice-mound-hatch.json.
Validation: `tools/quick_gate.sh door_ways_down_smoke local_spaces_synthetic_smoke chasm_smoke` PASSED, 6 of 6 tests,
7 Python modules, 190 s, on the tree of 02fdfae9d (logs /tmp/mume3d-gate-1153598). door_ways_down_smoke: 16 checks.
Next action: the user looks in the game (first person at 60221; the map camera over the chasm floor; the Shallow
Gulf 110683), then status done; the ice mound model on the user's yes to its price.
Blockers / unverified: the look in the game; Forward+/Compatibility not compared (no shader changed); at the play
angle the chasm's rock hides the floor's middle and the hatch alike (accepted chasm design, held only relatively);
found.json: no refresh needed (spaces.json hand places only). Old advisory claims on spaces.json (hobbit-holes-out,
lighthouse-agent) look stale; the two entries insert cleanly.
Proposed TODO / changelog text: FIX.217 ways down that could not be seen: the Ice Mound's door down (the bottom of
the chasm of Unqalome) was built in the room's far corner, inside the rock of the trail's face above it; it now stands
where the trail ends, over the Crypt Entrance's way up, and is climbed. In a miniature the arrow over a way up or down
stays shown (the Shallow Gulf's way down to the wreck showed nothing). A mound of ice for the hatch is briefed for
generation. Remaining: the look in the game.

The user, 2026-10-16: "217 also done, door is visible." Done. The Shallow Gulf 110683 arrow was not mentioned; its revision row stays open.
The user, 2026-10-16: "110683 is down, arrow down appeared" (the ship below is MAPEDIT.6).

### 2026-10-16 the user's look

"MAPEDIT.18 and FIX.217 both look good to me." Done.
