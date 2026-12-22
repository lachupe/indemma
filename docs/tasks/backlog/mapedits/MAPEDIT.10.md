---
id: "MAPEDIT.10"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.10"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "483-516"
closed: "2026-10-16"
---

# MAPEDIT.10 The Redhorn Pass (15257): boulders floating in the air, an open green valley instead of a mountainside

## Current triage

Floaters/green valley fixed in pictures; mountainside relief and straight dark edge remain (MAPEDIT.8/FIX.115).

Evidence: ["TODO.md:483 (live snapshot 2026-10-12)"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 483–516

- **MAPEDIT.10 The Redhorn Pass (15257): boulders floating in the air, an open green valley instead of a mountainside**
  *the user, 2026-10-05, screenshot in The Redhorn Pass (#15257, mume 16224941, 377,-151; exits [North] by the hidden
  door "looserocks", East, South)*, with MAPEDIT.9's "Add this map bugs to todo" (read from the picture, to be
  confirmed): a cluster of big faceted boulders hangs in the sky over the room, well above the ground; round the room
  the land is a wide, soft green valley with grass, where the words have "The trail twists east and south hugging the
  mountain side ... the top of the would-be treeline; a few haggard firs dot the view, and south there is naught of
  vegetation but low shrubs and harsh grass". Owner: Map soil (props seated on the stamped land after R.3 P1b-P3;
  the pass's relief, B.5). Open questions: the floating cluster is the "fallen rocks" prop or a side-kind band?
  Triage FIX.82 (2026-10-05) and the first part of the build (door seat, branch fix81-82-redhorn, 2026-10-07) in docs/history/todo-done-2026-10.md.
  solid under it (floors, faces, lips, masses; 337 and 286 pieces). Props stand on the lowest ground under their
  footprint (`MapProps.seat()`; 15161's boulder 0.31 over -> 0.08; the audit's default sample: boulders over 0.1,
  10 of 26 -> 1). The beds' banks cost the bands: in that sample 2,179 -> 2,079 band stones (left out on steeper
  ground) and 42 -> 51 with a foot 0.1-1.0 over their own floor. The cave's mouth north-east of 15257
  (cave:mume:16490480, a portal's footprint) has its rocks within -0.4..+0.7 of its ground since FIX.36 (3); its
  dark mouth still stands 0.9-1.3 over the rim that comes down to Mountain Trail: left, LocalSpaceRoot's.
  The valley: the land round every MOUNTAINS room of the world takes the mountains' ground -- the rooms' own rock,
  scree in patches, sparse growth -- whole beside the room and fading out by 3.6 cells along a line the land's noise
  breaks (`WorldTerrain.country_image()`, world_terrain.gdshader's `world_country`): 1,605 cells of open land on the
  whole and 710 in part; 976 of the 1,605 stand under 70, where the land was grass by its height. Rooms of other
  ground keep their own. **Open questions:** is the rock's reach (about two cells whole) right, and should HILLS
  rooms give the land round them their own ground the same way? The GPU compile of the changed land shader is
  unverified (parsed headless only).
  **Looked at and fixed, 2026-10-08 (captures-2026-10-08/mountains/mapedit10-15257-*-before/-after.png).** No boulder floats in today's
  pictures and the land round the room is the mountains' tan rock with snow, not green. What was still wrong there
  and is fixed, by rule: Bottom of a Crevice (15252), the fall north-west of the room, was taken for a hall (the map
  calls every deathtrap INDOORS): it "held" the sides of the three rooms round it (15254's ground dived 8.4 to the
  fall's floor, 4 under the land drawn in its cell; 15279's west side stood bare on a ruled edge), and its cell was
  a square of the land's own colours among the mountains' ground. A fall keeps no level floor
  (MapElevation.level_floor()), has no say in a side (MapPresentation.boundary()), is nobody to a band
  (RoomBands.band_across()), and its cell is open land to the mountains' country (WorldTerrain.country_image()):
  70 falls map-wide. redhorn_pass_smoke holds it (15254's ground within 0.3 of the land along that side; nothing of
  15257 and the eight rooms round it hangs over 0.3). Still wrong: the mountainside itself ("hugging the mountain
  side"): the land north and west is a broad open slope (the bake: MAPEDIT.8, b); a ruled dark edge where 15258's
  and 15279's floors end over lower land (FIX.115).

## Handoff

### 2026-10-15 night-mapedits (batch night/mapedits: MAPEDIT.29, 23, 7, 18, 11, 6, 13, 19, 10)

State: needs-verification. Scope taken in this batch: only the floating boulders / clear placement errors (the valley-vs-pass redesign is
MAPEDIT.8/9's, the ruled dark edge FIX.115's). Found nothing left to edit there: the props seat on the lowest ground
under their footprint (MapProps.seat()) and the fall 15252 has no say in the sides round it; redhorn_pass_smoke holds that
nothing of 15257 and the eight rooms round it hangs over 0.3 (ran in this batch's gate). For the user's eye: stand in
The Redhorn Pass (15257, 377,-151) and look round: no boulder floating; the land round it the mountains' rock. What
remains of this record (the mountainside relief north and west, "hugging the mountain side") needs the land's bake:
MAPEDIT.8 (b); the straight dark edge where 15258/15279 end is FIX.115. Undo: none (no entry changed).

### 2026-10-15 bake-mapedits (batch bake-mapedits: MAPEDIT.8, 9, 10, 11, 19, 23, 27, with MAPEDIT.16/18's land parts and LEGACY-the-redhorn-pass-and-the-great-gates; branch worktree-agent-a912028c11e0dbb07)

The one combined land bake (tools/world_bake.py into data/world, the user's approval of 2026-10-15), then tools/found_refresh.sh (found.json byte for byte as it was: nothing to refresh). Bake log, movers and scratch bakes: /home/aza/mume/storage/scratch-bake/bake-mapedits-2026-10-15/ (movers-tickets.txt: the rooms these inputs move; movers-drift.txt: what main's unbaked found footprints since 2026-10-11 move). Pictures (off-screen, xvfb-run, Forward+, shipped layers): /home/aza/mume/captures-2026-10-15/bake/<view>-before.png / -after.png.

State: needs-verification. The remaining "hugging the mountain side" (the land north and west a broad open slope)
is now the mountain: the raises north and west of Mountain Trail (15279) and north of 15254 (MAPEDIT.8 b) stand the
land 8-17 over the pass north of 15257 (the cells over the tunnels 15293-15303 rose 4-13; the tunnels are a cave's, not on
the land). For the user's eye: MAPEDIT.10-15257-play, -wide, -from-north (before/after). The ruled dark edge where
15258/15279 end over lower land is still FIX.115's (client ground, not the bake). Undo: as MAPEDIT.8's raises.

### 2026-10-15 the user's look (session mume-cf)

The Redhorn Pass in the game (main before the bake-mapedits land bake): "Redhorn looks good now, i didn't check the descs, but it impresses at least." No boulder floats and the land is mountain: accepted. The pending bake (MAPEDIT.8/11 drops and walls) changes the land round 15257/15279; a look after it lands is MAPEDIT.8's. Status: done.

## Root cause (2026-12-02)

Covered by FIX.792 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.
