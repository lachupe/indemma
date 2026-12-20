# House lab surface textures (FEAT.633 slice 19, 2026-12-17)

A material trial for the house lab only (`tools/house_lab/town_lab.tscn`, `tools/house_lab_view.gd`); nothing the game
draws reads these yet. Bound by `tools/lib/house_lab_looks.gd`; the table of layers, materials and mark rules is
`tools/house_lab/materials.json`.

Two layered textures (Texture2DArray, imported as `2d_array_texture`, 12 layers in 6 rows of 2 columns, 1024 x 1024 each;
the sources lossy WebP at quality 92), one layer a surface, in the order of `layers` in `materials.json`:

| File | Channels |
| --- | --- |
| `house_albedo_height.webp` (2048 x 6144) | rgb Color as authored (sRGB), a Displacement |
| `house_normal_rough.webp` (2048 x 6144) | rg NormalGL x, y (z rebuilt), b AmbientOcclusion, a Roughness |

All layers are ambientCG, CC0 1.0 (https://docs.ambientcg.com/license/); each layer's page and fetch date are in
`materials.json`. The pictures are in the store, not in git: `python3 tools/store_check.py pull house_materials`.
Without them the textured looks fall back to the clean colours, with one warning.

Remake: download the 1K-JPG sets named in `materials.json` into a folder under `<storage>`, then
`python3 -I assets/house_materials/pack_house_materials.py assets/house_materials <downloads folder> [...]`.

## Looks

`C` in the lab (or `--look=` for `house_lab_view.gd`) cycles:

- `debug`: role colours, markers.
- `clean`: flat material colours.
- `a`: plain tiling, box mapped in each piece's own space, colour and roughness only.
- `b`: world triplanar with normal maps, cavity shading from height, large-scale variation, and a per-house
  shade (`inputs.tint`) and age (a hash of the house key and seed) set as instance uniforms.
- `c`: `b` plus marks placed by rule (`marks` in `materials.json`): streaks under sills and eaves, damp at the
  wall foot, chimney soot, north and footing moss, corner and door-jamb wear, inside-corner and eave shade,
  cracks beside lintels on old or wide openings, one patched plaster area. Decals on Forward+ and Mobile;
  alpha quads on Compatibility. Each mark node has the meta `mark_rule`.
