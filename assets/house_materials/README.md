# House materials (FEAT.633)

The pictures every house of the kit is drawn with: walls, timber, stone, roofs, floors. Read by `HouseKitCrown.material_for`; the table of
layers, materials, shades and marks is `data/house_kit/materials.json`.

Two layered textures (Texture2DArray, imported as `2d_array_texture`, 14 layers in 5 rows of 3 columns, the last field empty, 1024 x 1024 each, BC7 with mipmaps;
the sources lossy WebP at quality 92), one layer a surface, in the order of `layers`:

| File | Channels |
| --- | --- |
| `house_albedo_height.webp` (3072 x 5120) | rgb colour (sRGB), a height: 0 the deepest joint, 0.65 and up the face |
| `house_normal_rough.webp` (3072 x 5120) | rg NormalGL x, y (z rebuilt), b occlusion, a roughness |

Video memory: 2.8 MB a field for both files, 42 MB in all, the empty one counted. A house reads the same number of textures whatever the number of layers.

Every layer is a scan or photo set of Poly Haven or ambientCG, CC0 1.0. Each layer's page and fetch date are in `materials.json`, the files'
sha256 in `data/asset-provenance.json`. The two pictures and their `.import` files are the store pack `house_materials`, not in git:
`tools/store.sh pull`. A checkout whose table has other layers than its pack draws wrong surfaces: land both together. The packing script writes
`house_layers.json` beside the pictures, `tools/store.sh push` records it in `data/store.json`, and the gate, the landing and the release refuse a table
whose layers, their order or their `make` differ from it (`tools/house_pack.py`).

Remake: put each set's 1K JPG files into a folder named by its id, then
`python3 -I assets/house_materials/pack_house_materials.py assets/house_materials <folder of those folders>`.
What is done to a set stands in its `make`:

| Field | Does |
| --- | --- |
| `top`, `blend` | leave out this share at the top (a ridge, a strip of moss) and fade the new seam over this share |
| `even`, `patch` | take out light and dark, and rise and fall of the height, wider than `patch` of the picture (0.07 where none is given), so that the tile does not show on a long wall: a hollow in the height map draws as a dark blotch |
| `hue` | the same for broad differences of colour |
| `heal` | spots that would show as a pattern, each `[x, y, reach, from x, from y]` in shares of the picture: covered with straw from elsewhere in it |
| `contrast`, `saturation`, `mean` | grade the colour; `mean` is what the whole layer averages to, so a tint in the table means what it says |
| `joints` | the share of the picture that counts as joint and darkens |
| `open` | how lit the middle of the picture is once its own shade is lifted to it (0 to 1), for a scan whose stones stand in deep shade |
| `rough` | the range the scan's roughness is laid into |
