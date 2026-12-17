# Height field: rendering, R0-R2 (branch height/render)

Binding design: `~/mume/storage/height-field/design/render.md` (section 1 retires, section 7 steps). Outputs, pictures and probe
data: `~/mume/storage/height-field/render/`.

## Done

- **R0** `tools/see_through_probe.gd` + `tools/see_through.py`: colour on a key background plus depth per pose, rays cast against the fine grid.
  New: `--retired FILE` counts the holes whose hit lies in a retired cell apart (`owned_key`, `owned_depth`).
- **R1** ring 0 on the grid's points, own meshes, `GroundHeight.at()` on the mesh's own triangles.
- **R2** the ownership switch and the retiring:
  - `WorldSurface.load_ownership()`: `MUME_SURFACE=off|data|all` (data by default), the mask from world.json `surface.mask`
    (`surface_mask.bin`, 1 bit a cell, LSB first, rows north to south, deflated); `MUME_SURFACE_AREA=x0,y0,x1,y1` keeps one rectangle;
    `MUME_WORLD_FINE=DIR` reads a trial bake's mask, plates and grid. No mask in the data: nothing owned (the Misty stub is gone).
    `surface.json` plates feed `RoomGround`.
  - `MapElevation.on_surface()` (grid, owned cell, not a deck, whole cells, not a settlement) and `retires_plate()` (on_surface, open-country
    terrain FIELD/FOREST/BRUSH/HILLS/MOUNTAINS, no way down through the floor). `MapRoomView.surfaced` = retires_plate.
  - Retired for such rooms only: floor plate (`MapTerrain.lay_floor`), the land's discard under the room (`GroundTextures.update_detail`),
    band bodies (`RoomBands.build_natural_boundary`), faces/cliffs/ribs (`build_face`), corner lips and masses, soil skirts, plinths; the
    land's `base` -0.3 is 0 where owned (shader `world_owned`, `WorldTerrain.show_owned`).
  - Props: `RoomGround` (plates from surface.json, round STUB plate of 6 units without): STAND content (spots, slots) is clipped onto the plate
    in `RoomLayout.resolve()`. EDGE content (ways up/down, doors, entrances) is not clipped: it stays where RoomWays puts it and stands on
    `GroundHeight.at()` (the land is continuous, so it has ground; a footing pad and the snap toward the plate's edge / corridor are NOT done).
  - Tests: `band_line_smoke` runs on `MUME_SURFACE=off` (retired pieces, reason in the file); `figures_ground_probe` reads the land under
    surfaced rooms and `figures_ground_smoke` allows 0.3 for a walk over it (a straight walk line over the land's curves).
    `architecture_allowlist.json`: room_layout.gd -> RoomGround (upward edge, with reason).
  - `tools/surface_owns_probe.gd`: per place, why a room is or is not retired; counts over the owned area; `--dump=` writes the retired cells.

## Numbers (release bake in data/world, 20154 owned cells; Forward+, 13 places, 16 quick poses each)

Rooms in the owned area: 15353 retire their plate; the rest keep it (water 1366, road 1163, way down 935, settlement 453, shallow 611,
not whole cells 271, indoors 116, decks 65, ...). Of the places: 8186, 7623, 8083, 8256, 15251, 15274 retire; 7625, 8551, 8569, 8490, 8207
(not whole cells) and 118738, 8088 (decks) keep their plates.
Holes with the hit in a retired cell (key + depth samples): surface off 329, on 173 (`real_probe_*/analysis.txt`). Not zero. What is left:
1-pixel seams along the cell line between a retired room and a still-plated neighbour (8256: 40 key samples, all on 8256's south edge against
8569, a half-cell room). Holes in the plated rooms themselves are the old ones (8551 depth 19764, 8490, 118738).
Frame (frame_cost_probe base, wall ms, off -> data): F+ 8186 38.0 -> 34.2, 8569 12.4 -> 11.1, 8256 11.2 -> 13.9 (noisy: gpu 2.7 -> 3.7);
Compat 8186 35.1 -> 27.3, 8569 13.0 -> 12.2, 8256 13.2 -> 13.0. Primitives -20%, draws -25..-30%.

## Left / next

- Seams at the border of retired and plated rooms: the plated side's face is built down to the neighbour's floor, not to `at()` along the side
  (design section 1, "Cells on the edge of an owned area": skip only where the ground meets within 0.5). Not done.
- Edge content: footing pads and the snap toward the plate edge / corridor, from surface.json `edge_content` and `corridors.bin`.
- R3 rock shader, R4 water (water rooms keep their plates), R5 dressing along curves (the bands are only retired, not replaced), R6 paint.
- 31 of the suite's tests fail with `MUME_SURFACE=off` as well on this branch after the step4 merge (terrain_smoke, side_kinds_smoke,
  rooms_eye golden stale, world_surface_smoke, ...): not attributable to R2; the two that failed only with the surface on are handled above.
  Full-suite results: `render/suite_r2` (before the merge), `suite_real_off`, `suite_real_data`.
