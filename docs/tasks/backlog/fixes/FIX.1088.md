---
id: "FIX.1088"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/1088-codex"
stage_note: "Python and lint passed. Named Godot smoke pending."
---

# FIX.1088 — variance_smoke measures an unbaked map: it loads the map and layers by hand, so no baked looks or grounds; opened as the game opens it, 9 checks go red
## Goal and scope

variance_smoke (map tier) passes on main 02b8384cac with two errors (the edit machine's b7 retest: "Passed with errors=: variance_smoke
(2)"; the same alone on the test machine 2026-12-11), verbatim:

- `ERROR: GroundHeight: the baked layout holds no ground records (`grounds`): run the bake` (MapRoomView.begin_build via
  variance_smoke.gd build())
- `ERROR: MapOverlay.resolve: no baked looks (rooms.json.gz `look`): run the bake`

The test builds its rooms from `MapCatalogue.load_map()` plus `OverlayMerge.load_files(MapSource.layers())`, by hand, not the
baked world the game opens (BakedMapLoad.open_map(), test_support's open_baked_map()). So every room it measures has no baked
look and no ground record: its checks guard a map the game never draws. Owned path: tests/variance_smoke.gd.

Fact and owner: none new; the test reads the bake's looks (BakedRooms.looks) and the baked layout's grounds (BakedLayout).

## Acceptance

- variance_smoke opens the baked map as the game does (open_baked_map()) and every check still reads a rule (same room twice,
  banks, hedges, road, rocks, roofs clear of the walls) on what the game draws; no error line; no check dropped without a reason here.

## Validation

variance_smoke by name, alone; tools/quick_gate.sh.

## Decisions and evidence

- Tried on fix/retest-b7-reds (not committed): only the load swapped to `open_baked_map(path)`. 9 checks go red (log
  <storage>/hunt/b7-variance-baked.log): `Room 12641 builds identically twice (0 and 0 meshes)`, the same for 5055, `The road room
  has a floor`, `The lid of 117683 starts clear of the walls: 9.15` (and 117694), `and rises to its own ridge: 13.55/13.60/13.65`,
  `and rises through it: 13.78`. Read: with the baked layout, MapRoomView.build_map_room() alone builds no meshes for those outdoor
  rooms (their floor and sides are drawn by the bake / the ground stage, which the test does not run), and the roof checks compare
  heights in frames that the baked layout moved (rooms at their world height). Each check must be moved to where its rule now
  lives (the drawn ground, the bake's sides, MapRoof in a built window), not loosened.
- Not FIX.746 (cobble albedo, old) or FIX.20 (bands look).

## Handoff / resume

Updated 2026-12-11. Round 1 is in `579b833f4d` on `fix/1088-codex`, including the
`MapOverlay.looks.is_valid()` fix for the Callable. The test machine ran 623 checks with both
loader errors gone and five failures in hedge span, outline spread, outline range, plan crossing
and ground closure. Round 2 is uncommitted. The ticket stays at `gate`.

The bake contains the hedge. `ways.json.gz` has no `sides.rows` entry for `5055:north|5057:south`
because that table lists ways through sides. `edges.json.gz` records the edge as `closed` with
`kind_by` set to `no exit` and `hedge` on both faces. `side_pieces.bin` supplies 17 thickets and
5 tufts marked as closing pieces, all in world tile `(66, -20)` on storey 0. `SideDraw` selects
the dense thicket model and uses the tile-local poses from `posed_here()` as instance transforms
in `MultiMeshInstance3D` layers under the tile's `Part_*` nodes. The part nodes share the tile's
origin. The tile node is placed by `tile_position()` relative to the window origin.

The test added `tile_position()` while the drawer still held its initial X origin of `1 << 30`
cells. This moved the poses about 17.18 billion units west of the room rect and terrain samples.
The drawer now takes `follow_origin(Vector3i.ZERO)` in the common test constructor, so the bank
and hedge poses use the same coordinates as the layout and ground. The hedge raster reads the
drawn mesh arrays through `GpuReadback.arrays()`. All five checks retain their original limits.
An offline projection reproduced the 15.00 gap and empty outline with the initial origin. With
the zero origin it found continuous span and foot coverage, outline spread and range above both
limits, and no 0.3-unit crossing.

`variance_smoke` opens the shipped map with `open_baked_map()`. That loader fills the layout's
grounds and takes the overlay's looks from `BakedRooms`. The nine failures in the earlier load-only
experiment came from the following test measurements.

| Failed check | Cause and replacement |
|---|---|
| Room 12641 builds identically twice | The road room's ground belongs to the terrain and its south bank belongs to `SideDraw`. Both room builds are still compared, and two independent side builds must emit identical, nonempty geometry and draw inputs. |
| Room 5055 builds identically twice | The room build leaves the north hedge to `SideDraw`. The test compares the room builds and the nonempty hedge batches, and looks up the same baked course from the neighbour. |
| The road room has a floor | `GroundHeight.land_draws()` assigns it to the terrain. The test checks the baked cell and terrain mesh, the west and east widths in `GroundTable`, and the fine route and verge samples the land shader receives through `LandPaint`. This replaces the shader-text check with a check of the detailed data the shader consumes. |
| 117683 eave at 9.15 and ridge at 13.55 | Its ground-storey room is capped. Building the whole cluster left only the storey-one lid, 4.6 units above the anchor used for the old assertions. `WindowRoofs` chooses the storey and positions its lid. The test fits it to the built walls and checks the mesh's eave and ridge in that lid's frame. |
| Chimney at 13.78 | The old test compared the upper-storey stack with the ground-storey eave and ridge. The stack and both bounds now use the same fitted lid's frame. |
| 117694 eave at 9.15 and ridge at 13.65 | This cluster has the same capped lower room and upper lid. It is rendered in a miniature, so the test uses `LocalSpaceRoot.add_lid_for()` and checks each storey's fitted roof. |
| Ridge at 13.60 | The Entrance Hall cluster (120172) has uncapped roof cells on two storeys. Its merged mesh could start at the expected eave and still end at the upper storey's ridge. The test checks the ridge of each storey's own lid. |

The bank and hedge assertions read the side drawer's posed meshes, bounds and materials. The bank's
loose fieldstones use their model texture, and the procedural stone-grain and fade checks run on the
kit's grey rock. Closed thickets use the dense model, so variety is measured in the drawn scales,
tones and outline. The 2.6-unit size requirement is measured on the transformed masses. Their seat
and closure are checked against the local ground in the plan and foot raster, with the original
0.3-unit crossing and 0.1-unit exposed-foot limits. The additional hedge sample checks dense
geometry on closed sides. Rock dressing and albedo, repeatable roofs, and plain-roof material
rules still run.

The changes are confined to the smoke and this record. The side, ground and roof owners already
supply the required draw data. Round 1 passed 226 Python tests, GDScript lint, test tier and diff
checks. Offline inspection confirmed the multi-storey clusters, the fine road samples and the
main hedge's plan and foot coverage. Round 2 passed GDScript lint, the diff check and 37 Python
checks for test tiers and fact ownership.

Round 2 still needs the Godot run `tests/run_all.sh --no-cache --no-shared variance_smoke` on the
current bake. Confirm all checks pass and neither loader error returns, then run `tools/quick_gate.sh`.
