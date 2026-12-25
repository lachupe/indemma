---
id: "FEAT.128"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.128"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---
# FEAT.128 — Land clutter: grass and flower models across the open land

Renumbered 2026-10-28 from the parked branch's FEAT.90 (taken on main by the animation lab). The code stays on
branch world/land-clutter (91e88f783 and the WIP after it); its FEAT.90 mentions are renamed when it resumes.

## Goal and scope

The user, 2026-10-22: our plains and sparse forests are "quite lame"; after seeing the textured grass (branch
terrain/plains): "absolutely, more of that!"; and "yes" to adding grass and flower models across the open land.

Before this, the open land had no grass or flower meshes: TerrainDressing dresses only the rooms built in detail,
PlaceCover only where a description names it, SurroundCover only an instance's surround, MapFiller only the forest
band's trees. The Quaternius Stylized Nature MegaKit's grass, clover, flowers, petals and mushrooms lay unused.

Scope: a land-wide clutter layer (`src/world/land_clutter.gd`, its shader `src/world/shaders/land_clutter.gdshader`),
a helper the window owns as it owns MapFiller: chunked MultiMesh, nearest chunks first, reach and density by the
Graphics dialog (an on/off row, the tier by small-prop detail), a distance sink by the camera's distance. Placement by
rule, from the same noise zones as the plains ground (terrain/plains' ground_surface.gdshaderinc: dry, lush, worn,
forest floor): Grass_Wispy where dry, Grass_Common where short or lush, Clover and Flower groups in lush patches,
Petal and Mushroom on the forest floor, pebbles on worn patches. Never in water, on roads or ways, in a room's
rectangle or a footprint, on rock, snow or steep ground; nothing in rows or on cell lines; seated on GroundHeight.

Owned paths: src/world/land_clutter.gd, src/world/shaders/land_clutter.gdshader, tests/land_clutter_smoke.gd,
assets/nature/megakit-clutter/ (a copy of the pack's models, in the store's nature pack), the NatureKit entries for
them, the Graphics row (graphics_settings.gd, graphics_dialog.gd). Hooks in map_window.gd: three lines, OK'd by the
coordinator before they are committed.

## Acceptance

- Off (Graphics row off) draws nothing; on, the open land near the player carries grass, and flowers in lush patches.
- No piece in water (classes and water level), on a road or way texel, in a blocked cell (built floor, town, footprint, claim; a room's cell unless open land the land draws),
  on rock, snow or ground steeper than the rule's limit.
- Every piece stands on GroundHeight.at() within a small tolerance (its sink).
- Density follows the zones: wispy grass where dry, common grass and flowers where lush, petals and mushrooms only on
  the forest floor, pebbles only on worn ground; a tier's density scales the whole.
- Frame cost measured before/after at a busy spot, several runs, with spread.
- Forward+, Mobile and Compatibility compile the shader.

## Validation

tests/land_clutter_smoke.gd (map tier, unlisted in tiers.txt; synthetic land plus --map checks), tests/architecture_smoke.gd
(no allowlist rise), tools/quick_gate.sh land_clutter_smoke architecture_smoke graphics_settings_smoke. Captures off
screen (Forward+) before/after in SCRATCH/land-clutter/.

## Decisions and evidence

- The rule for rooms' cells (the coordinator, 2026-10-22, on the plains being three quarters room cells): clutter
  stands in a room's cell whose ground the land draws (GroundHeight.land_holds()) and whose terrain is open ground
  (FIELD, HILLS, BRUSH, FOREST, ROAD), never on built floors, CITY, roads, water, footprints or claimed cells. In such a
  cell: (1) a clearing round the room's middle, a noise-warped blob, not a circle or square, thinning out gradually
  (CLEAR_MIDDLE 2.2 + CLEAR_SOFT 2.2 units, warped by up to WARP 2.2); (2) the walked corridors from the room's middle
  to the rooms its exits lead to (within 4 cells; to the side's middle otherwise) thinned to CORRIDOR_KEEP 0.3 within
  CORRIDOR 0.6 units, back over CORRIDOR_SOFT 1.4: a trodden way thins the grass; no runtime walked-clearance source
  exists (the bake's is the Python tools'), so the corridors are read from the catalogue's exits (Discovery-aware);
  doors' sides (DOOR_CLEAR 3) and portals' fronts (an exit into another frame, PORTAL_CLEAR 4.5) kept clear; the room's
  roads as its floor draws them (MapTerrain.clear_of_roads() on its road record); (3) no double dressing: room cells
  thinned to ROOM_THIN 0.85 (TerrainDressing's 9-14 tufts a field room), over ROOM_SOFT 8 units from the open land
  beside them, so the change never follows a cell's side. ROOM_CELLS is one constant: false keeps the clutter out of
  every room's cell.
- Zones: mirrored in GDScript from ground_surface.gdshaderinc (dryness, dry, lush, worn, the forest floor's drift,
  moss and crowns) and world_terrain.gdshader's class wander, by sampling the same tiling noise image
  (WorldTerrain.noise_image(), the land shader's `noise_map`) bilinearly with repeat at the same scales and offsets, in
  the same window-local xz the land shader uses (its zones move with the window's origin; the clutter is built again
  when the origin changes). Not mirrored: the land paint's `brush` (0 here) and the mountains' country (the clutter
  keeps off rock by height from 70, broken by the noise, as the land's scree line is). The flowers' patches are the
  clutter's own noise.

- Models: the MegaKit's licence file (assets/nature/quaternius-megakit/License_Standard.txt) says "CC0 1.0 Universal
  (CC0 1.0) Public Domain Dedication"; provenance entry quaternius-stylized-nature-megakit (data/asset-provenance.json).
  The models used are copied unchanged to assets/nature/megakit-clutter/ (the pack's own folder is .gdignore'd), as the
  rocks were to megakit-rocks/; they travel in the store's nature pack (`tools/store.sh push --only=nature` by the
  integrator). Without them the layer draws nothing.

## Handoff / resume

Updated: 2026-10-22 CEST. PARKED by the user ("Park number 4 for a while, make a TODO, write down a ticket").
Branch: world/land-clutter (pushed). Commits: 0e3776457 (this record), 91e88f783 (the layer: land_clutter.gd,
land_clutter_work.gd, land_clutter.gdshader, GraphicsSettings row, models in assets/nature/megakit-clutter,
tests/land_clutter_smoke.gd), then a WIP commit with the two map_window.gd hook lines (a `land_clutter` var beside
map_filler, `add_child(land_clutter)` in _init()) and the worker's last unfinished edits to land_clutter.gd.
State at parking: the worker was stopped mid-round; the WIP edits are untested. Captures before/after1-5, compat and
cost runs in SCRATCH/land-clutter/ (not yet reviewed by the user or the coordinator).
To resume:
0. RENUMBER FIRST: FEAT.128 is taken on main by the animation lab (90e917bcd). On current main run
   `tools/task_index.py new --kind=feature` for a fresh id, move this record's text there, and rename every FEAT.128
   mention on this branch (commit messages excepted). Never land two FEAT.128s.
1. Review the WIP diff in land_clutter.gd; finish or drop it. Merge origin/main; tools/store.sh pull + check.
2. Send the two hook lines to the coordinator ("Optimizations") for its OK (its condition: map_window.gd edits only
   those lines); until then they stay in the WIP commit, not for landing.
3. Measure frame cost before/after at a busy spot, several runs with spread (this machine's probe is noisy).
4. Run tools/quick_gate.sh land_clutter_smoke architecture_smoke graphics_settings_smoke and the full suite;
   ask before adding land_clutter_smoke to tests/tiers.txt (shared).
5. Show the user captures (their phone page), then hand over: branch, SHA, gate line.
Open: the zones mirror terrain/plains' ground_surface.gdshaderinc, which is not landed; land plains first or keep the
mirror in step. terrain_dressing.gd moving to the same models is a following round (no second copy of the rule).
The store's nature pack needs the megakit-clutter models pushed by the integrator.

## 2026-11-03: fed by the land cover reading (FEAT.196)

The study FEAT.196 (storage/land-cover-study/STUDY.md on arch) proposes feeding this layer a baked per-room cover map
(crops, grass kinds, flowers, heath, scrub, barren, wet; by MUME month) instead of the noise zones; see its sections 4.4 and 5.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
