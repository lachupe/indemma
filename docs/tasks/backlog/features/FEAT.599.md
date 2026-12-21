---
id: "FEAT.599"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.599 — One Python layout for 3l, 6w, 8s and 8
## Goal and scope

Port the shared Godot layout once for FEAT.586. Keep each mode's inputs and results distinct. Reuse the Python
way decisions in `bake/ways/land_ways.py` and `seat_pieces.py`. This ticket owns the single Python implementation
of `MapPresentation.raised_face` for 3l and 6e (FEAT.601). Switch both callers together.

## Acceptance

- **3l, no land (93.5 s cold)** — match room and space layouts, raised faces and front stairs
  (`layout_room`, `layout_space`, `layout_stair`). Move front-stair readers to pieces.
- **6w, stage 1 land (227.6 s)** — match the layout before notching, ledge courses and way ends.
- **8s, final land (201.0 s)** — match the seated layout, ground ends and way heights after notching.
- **8, final land with way records (102.1 s)** — preserve the placement search, selection of stored spaces
  and exact read-back check in `tools/found_gd/steps/found_tool.gd`. Match the answers in `found_land.json`, the full
  game layout and the decoded merged overlay in `overlay.var`. Reject inconsistent placements.
- All four steps run without Godot and exchange pieces only. Store placement and overlay results alongside
  the layout pieces. Migrate downstream readers including 8t. Only final exporters write the game's binaries.

## Validation

Use a prepared scratch run `$work` with its matching store. Before each command bring all preceding steps
up to date, through 2p, 6c, 7 and 8w respectively, including intervening consumers of the previous result.

```sh
python3 -m bake.step_folders try 3l --work="$work"
python3 -m bake.step_folders try 6w --work="$work"
python3 -m bake.step_folders try 8s --work="$work"
python3 -m bake.step_folders try 8 --work="$work"
```

Compare each mode and its outputs above with the corresponding Godot reference on the same map. Test a
front-stair edit and a placement that fails the read-back check.

Run the Python rule tests and quick gate. For FEAT.586 the coordinator compares a cold release with the same-input
whole-map reference, replays unchanged inputs with no recomputation, then checks a one-room edit against a clean
bake of the edit. Record which pieces changed. Timings are advisory.

## Decisions and evidence

Cold times come from [The release steps, one by one](../../../current/bake-pipeline.md#the-release-steps-one-by-one-measured-2026-12-12) (2026-12-12).

## Handoff / resume

Updated: 2026-12-13
Commit: branch feat/layout-py-base (wL0, the base of the layer workers)
Implemented: the base for a parallel port of 3l. `tools/layout_dump.gd` (throwaway, deleted at the switch) writes 3l's no-land
layout state at each layer boundary (B3, B4a, B4, B6, B8, B9, B9f, B10); `bake/layout_py/` loads them (godot_values,
boundary_dump) and compares a port's state exactly by field (exact_compare); `bake/ways/vec32.py` gained Basis and Transform3D,
bit-exact against Godot on a fixture.
Validation: the harness's emit gives the 3l pieces of the Godot reference with 0 differences; two runs differ only in timings
and memory stamps; every dump reads back and writes again with 0 differences; tests/test_layout_py.py.
Next action: six layer workers per the plan (the test machine's storage, bake-split/workers/layout-plan.md), then the switch.
Blockers / unverified: none

G1 (layers 1-3, branch feat/layout-g1-map): bake/layout_py map_catalogue, overlay_load, space_rules_load, layout_found, rule_settings,
layout_load.load() reproduce B3 with 0 differences (tools/layout_port_compare.py, ~6 s); vec32 is bake/shared/vec32.py. Not ported:
OverlaySchema's patch/space validators, the derive/live branches of SpaceRulesLoad and LayoutLand.find_decks (they raise NotStored /
FoundDecks), a terrain default that states props (TerrainProps). Notes: bake-split/workers/wG1-notes.md.

G6 (layer 9, branch feat/layout-g6-seat): the way-rule half of the vertical seat is ported: LandLayout.of_state reads the live
layout state for bake/ways (one reader for 3l and 6w/8s), LandLayout.scale_of keeps scale 1 inside an instance as MapLayout does,
bake/layout_rooms/seat_vertical.py asks the ways of the 395 seated spaces; from B8 their spots equal B9 for all 391 not placed by
hand. Integration branch: G3 and G4 merged, the seat driver (seat_vertical, commit_seat) runs B8 -> B9 with 0 differences; on the
merged tree with G7 too, B3, B4a, B4, B6 (stand and realise included), B8 and B9 are 0 (notes: workers/wG6-notes.md). The ways' World still reads the 3l
reference pieces as its room_facts Layout: a view of the live state replaces it before the switch.

Switch worker (branch feat/layout-switch, off feat/layout-g6-seat with feat/bake-batch-a merged, notes workers/wSW-notes.md):
Godot 3l reference of all six kinds kept (workers/wSW-ref, try 3l 115.9 s). bake/layout_rooms/layout_emit.py is the emit in Python,
one function a field; from B9f it gives every layout_room field but grounds_differ, every layout_space, and the layout_storey,
layout_land and layout_elevation pieces with 0 differences. Its LiveLayout (the room rules' Layout over the live state, each field
asked of the emit's function) replaced the reference pieces as the ways' Layout: B8 -> B9 still 0. Ported on the way: MapBuildings
(bake/layout_py/map_buildings.py), MapPresentation.raised_face (bake/layout_py/map_presentation.py, the one rule for 3l and 6e),
GroundEdges.cell_room, RectIndex.room_transform in any frame, the ways' material rule as RoomWays decides it since MAPEDIT.1430
(bake/ways/kinds.py; 8w's way materials change with it), FrontStairs.made (bake/layout_rooms/front_stairs.py).
Next action: GroundChoice.ground_shape/relief/edge + TerrainFacts.land_edge/flat_relief for the front stairs' heights (213 of 766
stairs differ: foot_by land vs plane), then GroundEdges.cell_grounds (grounds_differ), the sky cache check, the chain in produce(),
the deletions and the try 3l proof.
Blockers / unverified: none; the step is still Godot's until the switch.

Front stairs (branch feat/layout-switch-stairs, off feat/layout-switch, notes workers/wSWa-notes.md): the front stairs equal Godot's,
all 766 (layout_stair 0 differences from B9f, front_stairs.json byte-equal; the .var differs only in Godot writing schema as a
float). The 3l ground is bake/layout_py/ground_choice.py's Records: GroundChoice's records (f, g, e, rl, ed, s, h, q, S, bf, fd)
answered live over the layout state (ground_shape, TerrainFacts.land_edge/floor_grid/flat_relief, FaceDepth in
bake/layout_py/face_depth.py), given to the way rules by front_stairs.laid_of; any other record raises Unported, land LandAsked.
LandLayout's transforms are now vec32's float32 as RectIndex (one pair two storeys apart through a doubled frame measured
differently), and a way's crossed rooms are Godot's Array[String]. The emit and the seat proofs are unchanged.
Next action: GroundEdges.cell_grounds (grounds_differ), the sky cache check, the chain in produce() (it builds the ways over
front_stairs.laid_of after 9f), the deletions and the try 3l proof.

Switch, part C (branch feat/layout-switch-c, off feat/layout-switch-stairs with feat/bake-batch-a merged; notes workers/wSWc-notes.md):
3l runs the Python layout. transform_layout_rooms.produce() chains layout_load (1-3), layout_spaces (4a, 4b), relief_scale + solve +
apply_elevation (5-6), path_rules + water (7-8), the vertical seat over a World on the live layout (9), the front stairs over the
layout's own ground (9f), then the emit; the recipe row has no Godot and no props bridge, its data files are named. The sky keeps
SkyRule's memos: the flanks and every answer Godot asks afresh drop when the layout's versions move, the rest at MapBuildings
(SkyRule.forget); the chain's sky memos equal both Godot SkyRule instances of B9f on every room both hold. bank_side is one rule
(room_facts words.bank_named) for 6w/8s and the layout. Deleted: tools/layout_dump.gd and the LayoutPipeline observer hook.
Validation: try 3l on the step folders: 0 pieces changed against the Godot-written store (all six kinds), front_stairs.json and
.var byte-equal to the Godot reference, a second run changes nothing; try-all 3l..4 passes (3 and 3r: 0 changed). 61 s against 115.9 s.
Codex (one round, HOLD): the port's grid literals now read bake.shared.grid and the storey rule stops on a missing or broken input;
open from it: OverlaySchema's patch and space validators are not ported, and the palette is not yet one data file.
Next action: owner review list (workers/wSWc-notes.md "Left"): LandLayout's room_transform copies, the SHOULD-4 duplicates,
facts.json rows, the kinds material rule test and Changelog line, try 6w/8w, the overlay validators.
Blockers / unverified: bake/steps/layout_rooms.gd and bake/ways/front_stairs.gd stay: tools/lib/baked_fixture.gd (105 Godot tests)
and tests/door_local_parity_smoke.gd build their layout pieces with its emit_of/room_of; the bake no longer runs them.


Overlay check and look inheritance (D3, branch feat/layout-overlay-resolve, off feat/layout-switch-c; notes workers/wD3-notes.md):
no Python owner checked the shipped layers (the game checks them in GDScript; tools/place_envelopes.py held a copy of the envelope
check). bake/layout_py/overlay_check.py is now the one owner of OverlaySchema.patch_error/space_error and the terrain names;
overlay_load.read_file() stops a layer on the first refused entry with OverlayIO's text; place_envelopes imports its envelope check.
A room's look fields come through one resolver, room_facts overlay.Inheritance (RoomLook.compose's terrain, region, room merge,
also used by room_facts look.resolve): the paths (overlay_reads), the bridges and the decks (layout_found) read path_course,
boundaries and props inherited, the terrain PlaceFloor.terrain_of over the layout (rule_views.terrain_reader, room_facts Floors),
asked only where a terrain patch states a read field. ScopeError and TerrainProps are gone.
Validation: B3, B4a, B4, B6, B8, B9 0 differences; produce() against the Godot reference 0 differences in all six kinds,
front_stairs.json byte-equal; tests/test_overlay_check.py, tests/test_overlay_inheritance.py.
Next action: the rooms step's own layer read (room_facts overlay.read_layer) does not check; it reads the layers 3l checked.

Review fixes (w3lfix, on feat/layout-3l-ready, 2026-12-13, merged to main): one tree rule, room_facts trees.up_a_tree (RoomFacts.up_a_tree's port),
answers the elevation solver, the vertical seat, the front stairs and the buildings alike (World.up_a_tree no longer reads found.json
facts.aloft, so an overlay up_a_tree edit holds without a found refresh); one ground reach rule, bake/shared/ground_reach.py in Godot's
float32, for the paths and the placed ways (bake/ways/ground_reach.py deleted); the house model files 3l checks are in its step row's
data, so a skipped run cannot miss one; exit_rule keeps one exit_of and of_room; space_schema.py is the registered mirror of
SpaceSchema.said_display (fact space.display). 3l's Python changes way materials on purpose (MAPEDIT.1430/1433: 275 rooms and 308 ways
in 6w/8w, three ways gain into_rooms). Validation: produce() against the Godot reference 0 differences in all six kinds,
front_stairs.json byte-equal. Tickets: FIX.1133 (prop selection), FIX.1134 (ground palette).

Land modes & switch (feat/layout-land-base -> feat/layout-land-switch-final; notes workers/wSWITCH-notes.md, plan workers/layout-land-plan.md):
6e, 6w, 8s and 8 switched off Godot onto bake/layout_py (WorldSurface, LandCellFacts, WorldRows, GroundLand, land_input.of_step,
found_tool, layout_facts, baked_layout). Deleted bake_ways.gd, edge_land.gd and layout_dump.gd.

## Refresh 2026-12-22

Landed 2026-12-13: a58b640626. The steps 3l, 6e, 6w, 8s and 8 run on bake/layout_py; the "Next action" lines above are done work. It is part of every release bake since. Left: the shared proof of FEAT.586 (a bake without Godot): a cold bake compared, a one-room edit against a clean bake. Reviewed before landing (the record did not say so): step 3l PASS with warnings; land steps HOLD, answered in aef9c09724, no second verdict (<storage>/bake-split/neon/REVIEW-layout-switch-c.md, <storage>/bake-split/neon/REVIEW-land-switch-codex6.md).
