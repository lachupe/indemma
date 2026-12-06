---
id: "FEAT.268"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.268 — Giant landmarks at their true size: the room's playable zone scaled down onto them (radical idea)
## Goal and scope

The user's idea, 2026-11-12. A massive landmark is drawn **at its told size** in its one room, not shrunk to fit a
16 m cell: huge statues, towers, Durin's Bridge. Instead, **the room's playable zone** (where players and mobs stand)
is scaled down and placed exactly on the spot it describes. On Durin's Bridge that is a narrow strip in the middle of
the span. The user: "we just scale every player down and place the playable zone riiiight in the middle of the
durins bridge, where it is scaled down to exactly fit the spot, where the players and mobs can stand."

- Entering the room, everyone in it is drawn small: tiny figures on a vast object. Leaving, they are normal again.
- The game stays one room. No new fight rules: the narrowness is shown, not enforced.
- It touches:
  - the camera's zoom per room;
  - the characters' and mobs' drawn scale;
  - the mouse and picking;
  - the way in and out (a smooth change of scale at the side line);
  - how neighbour rooms see the landmark (whole, behind them, like the statue rule).

This reverses the 2026-10-08 statue rule (docs/statues/prominent-statues.md, "The huge ones"). That rule shrinks the
giant to fit the camera: Moria's bearer 9.1 m, the tomb colossus 11 m.

Candidates: Durin's Bridge (34275), Moria's black statue (42138), the tomb colossus (119186), Orthanc, the Endless Stair
and Durin's Tower on Celebdil. (The Argonath is not in MUME's map: no room in the adra or Pandora map names it; dropped
2026-11-13.)

## Acceptance

To be set after the decision. A first proof: one room (Durin's Bridge), the zone scale and the camera change on entry
and exit, without the world popping. The neighbours keep seeing the whole landmark.

## Validation

A capture walk into and out of the proof room, plus the user's eye.

## Decisions and evidence

- The user's message, 2026-11-12, in the coordinator session.
- Related: miniatures (docs/decisions/current-project-decisions.md "Directions, miniatures and instances") draw a
  big place small. This idea draws a big thing big and the people small.
- Decided by the user, 2026-11-13 (Discussions session):
  - **First proof: Durin's Bridge (34275).** Its Meshy model is already on main (assets/props/meshy-openings/
    Durins_Bridge.glb, placed by layout_hand prop `opening_durins_bridge`, 2026-11-05). Told as "a single great spring of
    fifty feet" (~15 m, one cell): the proof is the narrow deck over the void, the play strip mid-span, not the length.
  - **Neighbours see the players small too**: anyone in the scaled room is drawn at its scale for every viewer.
  - **Smallest figure scale 0.3.**
  - **Camera on entering or leaving: a smooth change over 0.5 s**, staying over the body.
  - **Which giants**: try all of them; the list and its order are to be discussed later with the user.
  - **Setup**: one hand row per place (model, told size, play strip) in the landmarks registry (FEAT.137); the bake fills
    floors, the connecting rim and sides, and verifies the fit; the runtime only reads the record.
- Review: storage-notes/discussions/SPECIAL-PLACES-REVIEW-2026-11-12.md (outside the repo, beside the checkout). Most of
  the runtime exists: a hand `scale` (room_positions.gd hand_scale, <= 1) already shrinks contents, the figure at the
  door, the crowd and the camera (walker room_scale, camera_controller.gd). Missing: a true-size flag so the landmark
  escapes the room's scale, the play strip's rect inside the cell, pick exclusion of the model, audio and CLOSEST
  scaling, a model manifest the bake can read (decks), the void under the bridge in its frame.
- Related: FEAT.255 (landmark model over a group of rooms), FEAT.230 (model seat), FEAT.271 (houses on a socket),
  FEAT.272 (ways up and down).

### Build, 2026-11-24 (Opus worker, branch feat/268-play-scale): one shared mechanism
- **The record** (bake output `play_zones.json`, git-kept, read by the game): per room id `{scale, zone: [[x, z], ...], stand: [x, z],
  source, row}`, in the ROOM'S OWN FRAME (x east, z south of its middle, room units, 16 across; never world or space
  coordinates, so a room moved or a cavern lowered a storey keeps its zone). Written by `bake/play_zones.py` (one writer), at the
  start of world_bake.py's planes stage beside the sites; `python3 -m bake.play_zones --out=DIR` alone, and
  `tools/preview_bake.sh --steps=play` (a second, no found refresh). No record: scale 1, FEAT.303's active area, nothing changes.
- **Sources, first wins**: (1) the hand: `data/overlays/play_zones_hand.json` `play_zones`, one row per place or room group
  (scale, a zone for the row and/or each room: `disc {at, radius}` (radius default 4 x scale: FEAT.303's disc at the figure's
  size), `rect {at, size, turn}`, `polygon [[x, z], ...]`), with provenance; a hand layer of bake/hand_layers.py (input of the
  planes stage, not the solve: an edit re-runs no height solve). A separate layer, not the landmarks registry (FEAT.137) the
  2026-11-13 decision named: rows are per room or room group (a cavern of eight rooms), not per landmark. (2) the cave shell's
  hook (below). (3) none.
- **Checks** (`fault()`; a bad hand row stops the bake, a bad cave row is listed under `refused`): scale 0.3..1; the outline
  simple with an area, inside the room; the stand point inside; room for one figure round it.
- **Runtime**: `PlayZone` (src/runtime/world/play_zone.gd) reads the record (BakeFolder, JsonFile.cached()); `PlayScale`
  (src/runtime/world/play_scale.gd) is the one figure size, MapWindow.drawn_scale() x the play scale: the body and the ghost at
  the door (Walker), the live crowd, other players and corpses (Navigator -> RoomOccupants.set_room_scale(), the crowd's
  anchor at the zone's stand point), theory mobs (RoomMobs: lattice, footprint and body at the scale, for every viewer, so
  neighbours see them small), the loot (GroundItemsView, held in the zone by `keep_in`). The camera follows the body's size
  (OrbitRig.room_scale, TravelZoom, CombatCamera), changing over PlayZone.CHANGE_SECONDS (0.5 s) into a zone and out of one
  (PlayScale.ease_seconds(), Walker.eased()); elsewhere 0.35 s as before. Picking reads the figure's drawn scale (FigurePick).
- **Standing**: `ActiveArea.zoned()`: the area is the zone's outline (holds, on_area, clamp_in, bounds); the ways to each exit
  stay (every exit reached; scenery keeps off them, at the zone's width) but nobody stands on them: a crowd too big stays in
  the zone (no ledge over the abyss). Scenery keeps off the zone as off FEAT.303's area.
- **Data in this commit**: Durin's Bridge 34275 at 0.4, a strip 5 x 0.8 mid-span on the deck (the model runs east-west);
  Gabil Felak 60, 61, 62, 63, 64, 67, 68, 73 at 0.4, discs at stated points of each room's own frame: toward the towers
  (60 NE, 61 N, 62 NW, 64 E, 73 E), the pool's shore (63 NW, 67 W), 68 the middle (the Blue Mountains session, 2026-11-24:
  the towers have no models yet, so repoint at their doors when they come).
- **The cave shell's hook** (for the Cave systems session, FEAT.212): the cave step writes `play_zones_cave.json` into the same
  bake folder before bake/play_zones.py runs: `{"rooms": {id: {"scale", "zone", "stand"?, "why"}}}` (`bake.play_zones.cave_row()`
  makes one). The zone may be any form above or a floor mask `{"mask": {"origin": [x, z], "cell": units, "rows": ["0110", ...]}}`
  (row 0 northmost, "1" standing floor), traced to the outline of its largest piece (`mask_outline()`): the hollow's own floor,
  not a scaled square. A hand row for a room wins over the cave's (`shadowed`). To wire it: run the cave step before the play
  step in the release and register `play_zones_cave.json` in bake/manifest.py OUTPUTS (kept `bake`).
- Tests: tests/test_play_zones.py (the record: forms, mask, checks, sources' order, the shipped rows), tests/play_zone_smoke.gd
  (the area is the zone, ways kept, nobody on them, mobs and loot in the zone at its size, the 0.5 s camera change).
- Not done: a true-size flag for the landmark model and its pick exclusion, the void under the bridge, audio and CLOSEST
  scaling (the review's list); the rest of the Blue Mountains rows (below); FEAT.352 (keep-back beside a city gem) is its own.

### Built: the room's own dressing at the zone's scale (the user's decisions, 2026-11-24; branch feat/268-props-scale)
- **Decided at bake time**: the record carries `dressing` (bake/play_zones.py DRESSINGS): `scaled` (default) or `none`, from the hand
  row or room (`"dressing": "none"`) or a cave row. The game reads it (PlayZone.dressing_of()) and draws it once as the room is built
  (ZoneDressing.lay(), called in MapWindow.make_room() after the props): no resizing later, no guess.
- **Scaled** (the user: "build props at the room's play scale"): the dressing is laid as a full-size room round the zone drawn back out
  to full size (RoomArea.dressing_of(): the zone and its ways / s about the stand point; TerrainDressing, FeatureDressing, PropSlots,
  PropAmounts, DialRanks keep off it), then drawn through one transform, scale s about the stand point, each piece set on the floor
  where it comes to stand (its height over the floor x s): MapProps' props (furniture, barrels, clutter, statues, signposts, the
  amounts) and the "Terrain_*", "Feature_*" and cave stalagmite/rubble batches with their extra ranks (BatchPoses and the dial's feet
  box rewritten; the dial's landmark re-marked at its new size).
- **Wall props** (the user: "in bake it should be still ok"): a prop mounted off the floor (MapProps.mounted()), hung, or set WALL/HANG
  (a torch, a banner, a mural), and a feature piece against a cliff face (DialRanks.FIXED), are drawn at s where they stand, against
  their own wall, never pulled toward the stand point.
- **Frame, full size**: floor, sides and feet, ways up/down and their frames, exit posts and signs, doors, ceiling and shell rock, a
  deck or way through (MapProps' unmovable: the bridge model, an arranged colonnade), a worked hall's colonnade, gem models. Theory mobs
  and live figures keep PlayScale.figure().
- **Durin's Bridge 34275**: `"dressing": "none"` (the user: "There will be no dressing, this is the room, this is the bridge"):
  MapTerrain lays no dressing, MapProps keeps only the deck (ZoneDressing.kept()). The strip widened from 5 x 0.8 to 6 x 0.9: the deck
  of Durins_Bridge.glb measured from the model is 0.97 across (z -0.48..0.49) for x -5..5 between the abutments (1.75 at them).
- Seen (preview, 2026-11-24): Gabil Felak 60 and 64 have no props or dressing at all (CITY under rock, nothing listed); 61, 62, 73
  have a statue and 68 a signpost, drawn at 0.4 near the stand point; 97368 beside them unchanged; floors unchanged against the release.
- Tests: tests/play_zone_smoke.gd (the laid area, a floor prop drawn at s on the floor, a wall prop at its wall, the deck and a room
  with no record untouched, a terrain batch, a bare zone's props), tests/test_play_zones.py (the dressing field).
- Not done: wood crowns (WoodCrowns) are not drawn at the zone's scale (no zone room is a wood); RoomMobs' keep-off reads props'
  footprints at full size round their scaled places.

## Handoff / resume

Updated: 2026-11-24 CET
Commit: see the branch feat/268-props-scale (the play scale landed in s1124e)
Implemented: the record (bake/play_zones.py, play_zones.json), the hand layer with Durin's Bridge and Gabil Felak, the cave hook,
the runtime (PlayZone, PlayScale, ActiveArea.zoned(), figures, mobs, loot, camera 0.5 s); the dressing at the zone scale (ZoneDressing), the bridge bare
Next action: land feat/268-props-scale; the user's look at 34275 and Gabil Felak (61, 68, 73 have props); then the follow-up rows: Gabil Felak's towers repointed at their
doors once modelled; the gallery Dum Khazdul 97310/97311 along its open north edge; the grand halls Felak Barazinkheled 30-33 and
Dum Khazdul 97325-97328 centred at 0.5-0.7; the cave shell filling play_zones_cave.json (Cave systems session)
Blockers / unverified: the giants' list and priority (to discuss with the user)
