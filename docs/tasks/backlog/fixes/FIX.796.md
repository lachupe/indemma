---
id: "FIX.796"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "d9075d8a2561 2026-12-11"
stage: "shots"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.796 — One surface, one light, one water: owners, height ranks and allowed light per surface (flicker, tearing, far light; root cause 2026-12-02)
kind: fix
priority: P1 (proposal). Steps 1-2 are small and remove what the user sees in every cave; steps 3-6 are the refactor.
Evidence and running notes: storage/rootcause-2026-12-02/findings/flicker.md. Read on main 2ee3a12a3, world pack of 2026-12-02 03:34.
Nothing here was run in Godot (the analysts' rule); what needs a live look is marked.

## Problem

Five bugs, one shape: several drawers lay a surface or a light on the same place, each by its own private rule, and nothing
says who owns the place.

1. **The dark is lit from behind (MAPEDIT.1251, REQ-64, and the grey in every cave picture).**
   - `src/runtime/render/map_lighting.gd` `ROCK_BACKDROP = Color(0.14, 0.13, 0.12)` is the background and the fog colour under rock
     and under a roof. It was tuned when lit cave walls came out at 0.18 on screen. The caves are now the shell's dark rock, 0.012
     dark sheets and a lantern pool; the constant stayed. It is the brightest large area in each of the user's cave pictures.
   - `apply_fog()`, in an instance: fog by depth from `eye + 2.5 cells`, complete 12 cells on, density 1.0, in that colour. A dark
     far wall is painted lighter with distance, and the band keeps its distance from the eye: "when coming closer, this sunny border
     moves away as well".
   - `apply_outside()`: `if in_instance:` the open sky's sun and fill (`open_sun_light`, `open_fill_light`, no shadows) light
     `RenderLayers.OUTSIDE_LAYER` whatever the body stands under. On that layer: InstanceSurround's Ground and Land plane, FrameLand's
     land and water, SurroundCover, SurroundSea. Deep in a hall they are sunlit. (Certain in code; which of the two the user sees at
     97368 and 61 needs one live look. Both are fixed in step 1.)
2. **The cave lid is torn (MAPEDIT.1261, REQ-69).** `bake/cave_shell/mesh.py` `build()` makes the walls as strips along the hollow's
   outline loops and the ceiling, the dark sheet and the floor as `grid_mesh()` cells (all four corners inside). They share no
   edge. The hole between a wall's top row and the ceiling's staircase closes only where the wall's lean reaches over it; by a
   void, an upright cut, an opening or in a tall room it does not. Measured: `tools/cave_shell_census.py --lid`, the troll caves:
   29 of 170 rooms, 118902 with 17 sight lines out.
3. **Third person breaks a cave (REQ-33).** `CaveShellDraw` has two sets, "map" and "inside", switched by one bool, the first-person
   switch (`side_draw.gd:186`, `window.ceilings_on()`). The free third-person camera (FIX.558) gets the map set: walls culled from
   behind, no ceiling, the rock's cap edge-on, a 4-unit cut cylinder. `MapWindow` and `LocalSpaceRoot.update_lids()` each hold their
   own two-state idea of the camera.
4. **Flicker (MAPEDIT.1285, and 978 in the same room).** 14532 is a room the surface owns: `MapTerrain.lay_floor()` returns before
   laying a floor (`if room.surfaced and terrain_type < WATER: return`), so the way down's hole (`RoomExits.stair_hole()`) is cut out
   of nothing and the land (`WorldTerrain`) has no hole. `RoomWaysBuilder.build()` still lays the way's level pieces (well, dark
   bottom, lip) on a land tilted [0.146, -0.0246]: seen in part, fighting along the line they share. In general: surfaces are kept
   apart by private constants (LAND_UNDER 0.3, UNDER_ROOM 0.03, GROUND_LIFT 0.05, top lift 0.06, well 0.02/0.05, HOLD_INTO 0.05 ...).
5. **Water is a square plank (REQ-16) and changes look cell by cell (MAPEDIT.1313).** Five drawers: WaterReaches (world land),
   FrameLand body sheets, the room's own plate as water (terrain.gdshader), `build_water_sheet()` (a `Grid.SIZE` square plane for an
   UNDERWATER room), SurroundSea. Which one a room gets depends on where it sits:
   - 11595 Under the Bridge: its neighbours are FrameLand body sheets; `FrameLandFile.sheet_room()` is false for it (storey -1),
     so it draws its own streaked plate with grass banks between two flat teal sheets.
   - 115873 Flooded Tunnel (seen from 115870): a shell room of water has no field, so its rectangular plate stays on
     (`map_terrain.gd` l.664) over a shell whose bed and banks wander: a rectangle of water through irregular rock.

## Why it was possible

- No owner. Light: three writers of "what lights this" (the sky table, the outside lights, the fog) with constants tuned against
  materials that were later replaced. Surfaces: every drawer picks its height. Water: every home of a room (world land, frame land,
  shell, miniature) grew its own water. Camera: each drawer asks "first person?" and treats the rest as the map camera.
- The cave shell is a second world drawn beside the room system (cave_shell.bin, the game's drawing only). Room code that lays
  water, ways and floors does not know the shell's shape, and the shell does not know them.
- The contracts that exist check files, not what is drawn: the shell has no "closed" contract, the light has no "nothing lighter
  than the lit room behind it" contract.

## Why it was hard to fix

- **The detectors do not read the layers that fight.** `tools/two_surfaces_census.py` is 0 in all 13 classes for 14532, 11595 and
  115870 (run 2026-12-02). Its own header lists as not read: a way's plate and hole lining, props flush with a floor, the cave shell,
  side pieces, a miniature's plate, soil skirts. Every item here is in that list. `tools/flicker_census.gd` (FIX.620) needs Godot and
  found nothing at three of its six rooms; 14532 was on its list and never explained.
- **Stills cannot show flicker**, and the pipeline verifies by stills (FIX.620's verification: "UNSURE: flicker can't be seen in
  still pictures").
- **The fix tried was for a neighbouring thing.** MAPEDIT.1285's only commit (6f4e4b192, B10a) moved where the opening stands; it
  cut no hole in the land and gave the slab no rank. It was not Godot-smoked and no bake ran; it was staged on a still.
- **A found class stayed a report.** `lid_hole` was written for MAPEDIT.1261 on 11-28 (7f52eee0e), opt-in (`--lid`, 20 minutes),
  no gate. The shell was then rebuilt four times (FEAT.453, FIX.777-780, PERF.48) without it.
- **Three of the items never had a fix at all.** 1251, 1257, 1261 and 1313 read "Outcome: pending"; the 12-01 triage sweep staged them
  because their filing commit named them (see partial-fable-notes-stopped.md). The user was shown "landed" for nothing.
- **Each constant was right once.** ROCK_BACKDROP fixed "the sky reads black" in October; the outside lights fixed "a flat
  grey-green haze" at house doors. Each new look changed the scene under them and nobody owned the sum.

## Solution

One ticket, six steps, each lands alone and is gated. Order by what the user sees first.

1. **CaveLight: one record of the dark (S).** In `map_lighting.gd`, replace `ROCK_BACKDROP`/`ROOFED_BACKDROP` as free constants
   by a derived value: `backdrop = fog_color = DARKEST_LIT * 0.5`, where DARKEST_LIT is the on-screen value of the shell's rock under
   the underground fill alone (computed from the same numbers `flat_light()` uses and the shell's base colour, no picture). Fog under
   rock only ever darkens: assert `fog_color <= ambient * rock albedo`. `apply_outside()`: outside lights get strength only when
   `sky == OPEN`, `mouth > 0`, `looking_out`, or the room is ROOFED with a door out (the cases they were made for); 0 under rock with
   no mouth. Delete `UNSEEN`, `VOID_BACKDROP` and OpeningDark's own blacks as separate numbers: all read CaveLight. Foam and other
   self-bright terms in terrain.gdshader / water_surface.gdshader multiply by the light's share (`water_sun` exists; add the fill).
   MAPEDIT.1257: the lantern's strength and reach become two named numbers in the same record; set them with the user in one look
   (proposal: lantern 0.6 -> 1.1, pool about three body lengths), because lantern, fill and backdrop only read right together.
2. **ViewRegime: map, third, eyes (M).** One enum on the window (`MapWindow.view_regime()`), set by the camera controller from the
   camera's pitch and distance, not from the first-person switch. `CaveShellDraw.follow()`, `MapWindow` (l.1742), `WindowRoofs`
   and `LocalSpaceRoot.update_lids()` read it. Third: the inside set is drawn (high walls, ceiling, dark), and what stands between
   eye and figure fades by the existing cut (`cut_away()`, applied to walls and ceiling too, radius by distance). Delete the bool
   `inside` parameter and `ceilings_on()` as a camera test.
3. **A closed shell (M-L).** In `bake/cave_shell/mesh.py`: the ceiling, dark sheet and floor are cut to the same outline loops the
   walls stand on (triangulate the band between the grid's edge and the loop: the loop points are the band's outer edge, shared with
   the wall's top and bottom rows by index after welding). Lean and bump move the shared points, not one side. Tile cuts keep the
   shared edge. `lid_hole`, `open_edge`, `rim_step` and `stray_shard` then count construction faults only.
4. **Surface registry (M-L).** `src/shared/ground/surface_rank.gd`: the list of layers that may lie at a walked height (land, frame
   land, plate, pad, deck, way piece, well, prop base, water, shell floor) with one rank each and ONE separation step
   (`SurfaceRank.offset(layer)`). Every private constant named in Problem 4 is replaced by it. A way's opening is a record the owner
   of the ground cuts: add `WorldTerrain` holes (the footprint mask already rounds holes for spaces: reuse `mark_rect()` with a
   "hole" bit) and have `RoomWaysBuilder` ask the ground's owner for the surface at the opening instead of assuming a level floor
   (lay the lip on `GroundHeight.at()`, the well under it). The bake writes each runtime layer's footprint and height into
   surface.json so that `two_surfaces_census.py` reads ALL ranks; its "not read" list becomes empty or the census fails.
5. **One water (L).** A water body is the connected rooms of water in one frame and storey (the bake already makes `bodies` for
   frame lands and reaches for the world). Each body has one sheet, one shader (`water_reach.gdshader`, the look the user likes in
   the world), one level, and a mask: the land's water mask, the frame land's body, or the shell's hollow under the level (the shell
   bake writes it: it already makes `water_bed()`). Delete: the room plate drawn as water (terrain.gdshader's water branch for whole
   water rooms; creeks and pools inside a land room stay), FrameLand's `Water<id>` look `BODY_LOOK`, `build_water_sheet()`'s square
   plane (an underwater room's sheet becomes its body's sheet at the body's level). A storey under a body (11595) belongs to the
   body over it by the bake's rule, not by `sheet_room()`'s point test.
6. **Moving checks (S).** `tools/flicker_probe.gd`: for a room, render two frames with the camera moved 1 cm and count pixels whose
   material id changes on a walked surface (an id pass, not colour). Light job, on request; it is what verifies flicker tickets
   instead of stills. Add `--lid` to the package's census run for changed frames only (34 s a frame).

Deleted by the end: ROCK_BACKDROP as a free constant, the `inside` bool, the per-pair height constants, four of five water drawers,
`flicker_census.gd` and `deck_surfaces_probe.gd` (the registry census covers them).

Size: about 5-7 worker days in all; steps 1 and 2 about one day together and independent of the bake. Steps 3 and 5 need a bake
(CSH file version up; the game keeps reading the old file until the bake, as FEAT.453 did).

## Contract tests

- Light (rule, no map numbers): for each sky in SKIES and each instance state, `fog_color` and `background` luminance are not
  above the luminance of the place's rock under its fill. Under rock with no mouth, every light whose cull mask includes
  OUTSIDE_LAYER has energy 0.
- Shell: every edge of a storey's welded hollow mesh (floor + walls + ceiling + dark) is used by exactly two triangles, except
  edges on a declared opening (way, shaft, built room side). Ratchet 0, in the shell bake's own test on the synthetic caves of
  tests/test_cave_shell.py and as a hard count in the bake's check.
- View: an architecture check that no file outside the camera controller tests first person to choose what to draw (forbids the
  old way across the tree, as P2 allows).
- Surfaces: no two registered surfaces of different owners within `SurfaceRank.STEP` over more than MIN_AREA, on the baked world,
  all ranks read (the census's "not read" list empty). A walked opening has a hole in whatever owns the ground under it.
- Water: every water room belongs to exactly one body; no water fragment outside its body's mask; one water shader is loaded by
  the room and land drawers (forbid-list of the old ones).

## Verification on the user's rooms

Live or moving looks, because stills cannot show flicker or a fog band. The user's words are the test.

| room | look | passes when |
|---|---|---|
| 97368 Dum Khazdul, 61 Gabil Felak | first person, look down the hall, walk towards the far end | nothing far is lighter than the near walls; no band that keeps its distance |
| 101448 A Domed Chamber | third person | the backdrop is darker than the rock; the lantern lights about three body lengths |
| 118902 Lofty Cavern | first person, look up and round | no grey shards; `cave_shell_census --lid` 0 for the frame |
| 112302 Rough Fork | third person, low orbit, then first person | the tunnel reads as a tunnel in both |
| 14532 A Wooded Ridge | third person, orbit round the way down east of the figure | the way's piece is whole and steady (also MAPEDIT.978) |
| 11595 Under the Bridge | from above | the river is one water west to east, through the bridge's cell |
| 115870 / 115873 | first person from 115870 looking south | the water ends at the rock, no straight edge, no bright dotted line |

## Covers

| item | room | what |
|---|---|---|
| REQ-83 | 113517 | an underground cave drawn as black sheets ("cave is still broken here") | added 2026-12-02 |
| MAPEDIT.1251 | 97368 | far objects lit in a dungeon (step 1) |
| REQ-64 | 61 | objects in the dark lit by something (step 1) |
| MAPEDIT.1257 | 101448 | lantern stronger (step 1, tuning with the user) |
| MAPEDIT.1261 | 118902 | tearing in the cave lid (step 3) |
| REQ-69 | 118902 | "Still exactly the same tearing" (step 3) |
| REQ-33 | 112302 | tunnel breaks in third person (step 2) |
| MAPEDIT.1285 | 14532 | way down's plate flickers (step 4) |
| MAPEDIT.1313 | 11595 | one cell of other water (step 5) |
| REQ-16 | 115870 (water of 115873) | water a square plank in a cave (step 5) |
| MAPEDIT.978 | 14532 | "the ladder is flickering": the same way as 1285 |
| MAPEDIT.270 | 1983 | "exit down is flickering" |
| MAPEDIT.1135 | 107788 | flicker (FIX.620 list) |
| MAPEDIT.1245 | 1647 | flicker below the pier |
| MAPEDIT.413 | 116166 | bridge flickers |
| MAPEDIT.778, 860 | 105219 | rooms flicker (props flush with the floor, FIX.571) |
| MAPEDIT.805 | 17246 | flicker |
| MAPEDIT.913 | 1618 | two grounds and piers |
| MAPEDIT.916 | 108329 | two grounds mix |
| MAPEDIT.919 | 11509 | north flickers |
| MAPEDIT.936 | 117079 | terrain conflict |
| MAPEDIT.957 | 117087 | double terrain |
| MAPEDIT.1237 | 118677 | area on bridges flickers |
| MAPEDIT.940 | 9229 | lid open looking west (step 2/3; check it is the shell's lid, else a roof's draw distance) |
| MAPEDIT.260 | 110683 | square water piece (step 5) |
| MAPEDIT.545 | 13144 | "a square watery room" (step 5; the dock itself is another class) |
| MAPEDIT.111 | 7013 | "the water is square" half (step 5; its blocked exits are class B) |

Fold in as parts of this ticket, then close: FIX.620 (flicker class), FIX.719 (stacked storey plates), FIX.571 (props flush with
the floor), FIX.378 (bridge drawn twice). They are step 4's layers.

## Not this class

- MAPEDIT.1257: not a defect, a tuning wish. Kept in Covers only because its number must be set with step 1's.
- MAPEDIT.1206 (110036, "no tunnel to the south, south is the lake"): a shell opening towards water (census `water_tunnel`),
  class B (exits and openings); step 5's body mask gives that fix its water edge.
- FIX.747 (the shell lays no stated floor): class J (materials), not here.
- None of the nine items is a layout move.

## Handoff / resume

Updated: 2026-12-02 (coordinator)
Commit: none (filed from the root-cause run; analyst notes storage/rootcause-2026-12-02/findings/flicker.md)
Implemented: nothing yet; this record is the analyst's ticket as written.
Validation: none yet
Next action: the coordinator assigns a session; the Covers map edits point here.
Blockers / unverified: the analyst marked which backlog additions were found by title only; check them before closing any.

Slice 1 (2026-12-10, bug fixes session, branch fix/796-deck-water): the deck's own water under a frame's land. tools/flicker_census.gd
(now naming up to six nodes per fight in `drawn_by`) on the 14 Covers rooms found one big class: "FrameLand/Water | floor", 712 m² at the
Light Jetty 1647/1646 and 512 m² at the Fishing Pier 1618, gap 0.0. The piers are decks (bridge rooms) in the Grey Havens' sea body;
MapTerrain.build()'s bridge branch laid each its own water sheet at deck_water() (the body's level, -1.2) under the FrameLand sheet at the
same level. The world had the rule (GroundHeight.land_under_deck(): the land draws the water, the deck lays none); a frame with a land had
not. FrameLandFile.land_under_deck() is now the one entry for every room (the world through GroundHeight.land_under_deck(), a frame through its land's body plane: a deck whose middle lies in a body); MapTerrain's bridge branch and terrain_smoke read it; the
frame_land_made_up smoke checks water_under() both ways. Census after: no water fight at 1647 or 1618; left there only prop seams under
0.2 m² (the jetty's own pieces, the land at its posts). Other classes the census saw are small (< 2 m²: floor|land, bridge props,
flowers, door leaves) and stay open. Still open in this ticket: step 4 (surface registry), step 5 (one water).
Slice 2 (2026-12-10, bug fixes session, branch fix/796-surface-rank): step 4's first half, the surface registry. One owner,
`bake/surface_rank.py` (STEP 0.02, LAND_UNDER 0.3, EASE_OVER_LAND three steps, a rank per layer); `tools/gen_surface_rank.py` writes the
game's copy `src/shared/map/height/surface_rank.gd` (class SurfaceRank, `SurfaceRank.offset(layer)`), held to the owner by
tests/test_surface_rank.py (generated so the game keeps consts, as BAKE.20's land codecs; the bake's Python and the census import the
module, so no number is written twice). Ranks over the walked floor: land -LAND_UNDER; surround ground -3; frame land and a space's foot
ground -1; plate, pad, deck, way piece, prop base, water, shell floor 0 (the one owner of the ground there); well and apron +1; cover +2;
track +3. STEP is today's smallest working gap (the apron and the well's lining over the floor); no two layers that can overlap are now
closer than it (cover and apron were 1.5 cm apart, cover and track 2.5 cm).
Moved (a visible change of a few cm, one look later): a frame's land under a room's floor 0.03 -> 0.02 (FrameLand and bake/frame_land.py:
the open land past a room bakes 1 cm higher, so frame_land.bin changes at the next bake); a space's foot ground (LocalSpaceRoot GROUND_DROP)
-0.03 -> -0.02; the place cover 0.035 -> 0.04 (times the drawn scale); a well with no floor under it runs 0.02 past the lower floor, was
0.05. Kept: LAND_UNDER 0.3, the eased edge 0.06 (TerrainFacts.land_edge(): bake output unchanged), apron 0.02, track 0.06, the well's
lining top and dark bottom 0.02, the surround ground 0.06 (InstanceSurround GROUND_SINK). Deleted: ReliefMaths.LAND_UNDER and EASE_LIFT
(25 readers read SurfaceRank), FrameLand.UNDER_ROOM, LocalSpaceRoot.LAND_UNDER and GROUND_DROP, InstanceSurround.GROUND_SINK,
PlaceCover.LIFT, PlaceEnvelope LIFT and TRACK_LIFT, the census's own LAND_UNDER and UNDER_ROOM, and two no-op heights (BankMesh
GROUND_LIFT 0.0, FrameLand SHEET_RISE 0.0). flicker_census.gd's CLEAR is SurfaceRank.STEP.
Not surfaces, read wrong in Problem 4: CaveShellDraw GROUND_LIFT 0.05 and the shell top's 0.06 set the palette's `lift` uniform
(palette.gdshaderinc: a colour brightening), as does WayRubbleLook.LIFT; GroundWayBuilder.HOLD_INTO presses a climb's holds 0.05 into the
rock face, sideways. They stay. Contract: tests/test_surface_rank.py forbids a new const named LIFT or UNDER of a float in src/ and bake/
GDScript, and a numeric LAND_UNDER, UNDER_ROOM or EASE_LIFT in bake/, tools/ or tests/ Python, outside tests/surface_offset_allow.json
(each entry with the reason it is no surface: HUD, labels, markers, camera, colour, bodies under water or decks); a gone entry must
leave the list. facts.json row surface.rank (forbids the deleted names).
Unverified (needs Godot after the coordinator's landing gate): the smokes touched (frame_land_made_up, ground_edges, ground_height,
portal_icons, redhorn_pass, ground_audit), the class cache for the new class, flicker_census on the Covers rooms, and one look at a frame
land room, a foot ground and the place cover. Needs the frame land bake stage.
State note, step 4's second half (not started): WorldTerrain already cuts a way's opening (facts row way.land_hole, FIX.879 set_cuts), so
what is left is RoomWaysBuilder asking the ground's owner (lay the lip on GroundHeight.at(), the well under it) instead of a level floor;
the bake writing each runtime layer's footprint and rank into surface.json so two_surfaces_census.py reads all ranks (its GAP 0.032 then
becomes SurfaceRank.STEP and its "not read" list empties); land_vertex.gdshaderinc's `base = -0.3` default (always set from SurfaceRank by
WorldTerrain) and PlaceCover's 0.004 a patch stacking inside the cover layer are the last literal copies seen.

## Requests of 2026-12-01 held here (verbatim; filed 2026-12-02)

The user's own requests from their install, analysed in the root-cause run and taken off the requests Worker once held by this
ticket (the user, 2026-12-02: "If the tickets have either mapedit OR fix ticket filed, then they may be removed"). The picture of
each is kept at <keep>/finds/request-pictures/<request id>.webp.

- REQ-16, request 9db0c0f73ce52312badea56f847ab89f, 2026-12-01 21:01, room Dark, Damp Cavern (115870): "This is not really the way water should behave. Its just a square plank on top of whatever is in the room. FABLE THIS. Fable review code and handling of terrain in instances. we got to get it to work better"; picture <keep>/finds/request-pictures/9db0c0f73ce52312badea56f847ab89f.webp.
- REQ-33, request 7c5865c5f801ffe390b83057c832aa80, 2026-12-01 21:23, room Rough Fork (112302): "only issue with this tunnel, it looks like this from this perspective. I.e. breaks if i look at it in third person. But it is ok in FPS!"; picture <keep>/finds/request-pictures/7c5865c5f801ffe390b83057c832aa80.webp.
- REQ-64, request edc4d22cfb432bc7c6e6e0d422f0240f, 2026-12-01 22:17, room Gabil Felak (61): "Objects in the dark, out there are still illuminated by something. Not coming from above or the sky now, but something"; picture <keep>/finds/request-pictures/edc4d22cfb432bc7c6e6e0d422f0240f.webp.
- REQ-69, request 072c569316806abec62adbb9fbe90ede, 2026-12-01 22:23, room Lofty Cavern (118902): "Still exactly the same tearing"; picture <keep>/finds/request-pictures/072c569316806abec62adbb9fbe90ede.webp.
- REQ-83, request b191f2f0f11c5169205a28b0fd11050b, 2026-12-01 23:30, room Excavated Tunnel (113517): "cave is still broken here"; picture <keep>/finds/request-pictures/b191f2f0f11c5169205a28b0fd11050b.webp. New to this ticket: an underground cave drawn as black sheets ("cave is still broken here").

## Covers (2026-12-02)

Open P1 fixes that are cases of this ticket (each carries `covered_by: "FIX.796"`); its proof checks each one's acceptance:

- FIX.778: Cave wall shows a long straight ledge band (Troll Warrens lair 6858)
- FIX.779: Grey gap at a corner of the cave ceiling (Troll Warrens lair 6858)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (d9075d8a25 2026-12-10 FIX.796 step 4: one surface registry, one rank each, one step (Surface); not re-verified by picture.
