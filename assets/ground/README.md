# Ground surface textures (POC, branch terrain/plains, 2026-10-22, rounds 1 and 2; 28 layers since FEAT.288, 2026-11-15)

Read by `src/runtime/world/shaders/ground_surface.gdshaderinc` (the land's grass, brush, forest floor, marsh, shore, stony
ground and the ways' earth and gravel), Forward+ and Mobile
only. Bound by `WorldTerrain.ground_surface_maps()` (`GROUND_MAPS`); `MUME_GROUND_SURFACE=off` draws the old flat
colours to compare.

Two layered textures (Texture2DArray, imported as `2d_array_texture`, 12 slices stacked top to bottom, VRAM compressed
BPTC with mipmaps; the sources lossy WebP at quality 92), one layer a ground, in this order (the shader's `GS_*`
constants and its table: mean colour, hue kept, bump strength):

| Layer | Made from (ambientCG, 1K-JPG) | Used for |
| --- | --- | --- |
| 0 | **Grass004** | wild, drier meadow grass (dry swathes, slopes, brush) |
| 1 | **Grass001** | short grass with clover: the base grass |
| 2 | **Grass003** | dark lush grass (wet ground, hollows, marsh) |
| 3 | **Ground037** | worn ground: thin grass, moss, bare earth in patches |
| 4 | **Ground023** | soil with fallen leaves: the forest floor |
| 5 | **ScatteredLeaves009** | deep leaf litter in drifts |
| 6 | **Ground103** | packed earth: trails, a road's dirt |
| 7 | **Ground079S** | fine gravel: a road's gravel stretches, stony paths |
| 8 | **Ground106** | wet soil: marsh mud |
| 9 | **Ground054** | sand: the shore band |
| 10 | **Ground068** | moss and red-brown earth: heath (the brush class) |
| 11 | **Ground086** | moss, earth and flat stones: stony hill ground (the stony class off mountain land) |

| File | Channels |
| --- | --- |
| `ground_albedo_height.webp` (1024 x 12288) | rgb Color as authored (sRGB), a Displacement |
| `ground_normals.webp` (1024 x 12288) | rg NormalGL x, y (z rebuilt), b AmbientOcclusion, a 255 |

Made by `pack_ground.py` (in git beside this README): `python3 -I assets/ground/pack_ground.py assets/ground
../assets/downloads/ambientcg-ground-2026-10-22 ../assets/downloads/ambientcg-ground2-2026-10-22` (channels resized
with Lanczos and merged; no other change). It prints each layer's mean colour, which `bake/shared/cover_codecs.py` `LAYER_MEAN` holds
(generated into the shaders; tests/test_cover_look.py checks it against the installed pack): the land's own grass keeps the palette's
colour, the cover's grounds their picture's muted mean; the pictures give grain, relief and a little hue.

Sources (fetched 2026-10-22; the zips, unpacked sets and the compared previews kept in
`../assets/downloads/ambientcg-ground-2026-10-22/` and `../assets/downloads/ambientcg-ground2-2026-10-22/`, FETCHED.md
in each):

- https://ambientcg.com/view?id=Grass004, Grass001, Grass003, Ground037, Ground023, ScatteredLeaves009, Ground103,
  Ground079S, Ground106, Ground054, Ground068, Ground086 (`https://ambientcg.com/get?file=<id>_1K-JPG.zip`)

Licence: CC0 1.0 Universal (public domain), https://docs.ambientcg.com/license/ — free to use and redistribute, no
attribution required (credited here all the same; the user checks licensing).

The two pictures and their `.import` files (19.6 MB) are meant for the store as a **ground** pack (`packs/ground`,
to be named in `data/store.json` by whoever lands it), not git. This README and `pack_ground.py` stay in git. Without
the pack the land draws its old grass and wood and warns once.

## 28 layers (FEAT.288, land cover phase 2)

The array grew to 28 layers for the land cover (bake/shared/cover_codecs.py LAYERS names them; layers 0-11 keep their places). Both
pictures are 2048 x 14336: the layers in two columns, row by row (a WebP is at most 16383 px a side); the `.import`
files say `slices/horizontal=2`, `slices/vertical=14`. Sized for the ThinkPad: 1K layers as before, about 78 MB of VRAM for
the two arrays (BPTC with mipmaps), no reduced Compatibility set. Layer 27 is the mountains' snow (Snow006: its Displacement in the albedo's alpha, its NormalGL in the normals; PERF.62).

| Layer | Made from |
| --- | --- |
| 12 | Rock030 (from assets/mountain) |
| 13 | Gravel040 (from assets/mountain) |
| 14 | Ground048 (tilled soil) |
| 15 | Rock029 (cracked, parched earth) |
| 16 | Granite002A |
| 17 | Rock051 (layered rock) |
| 18 | Rock035 (dark rock) |
| 19 | PavingStones128 (flagstones) |
| 20 | PavingStones046 (cobbles) |
| 21 | Tiles038 |
| 22 | Marble012 |
| 23 | Planks029L (assets/props/ambientcg-planks; flat height and AO) |
| 24 | the user's elven paving (assets/elven_floors/paving.jpg; flat height, flat normal) |
| 25 | Rock060 (hewn cave rock) |
| 26 | ThatchedRoof001A (straw) |
| 27 | **Snow006** (the mountains' snow; `../assets/downloads/ambientcg-mountain-2026-10-21/`) |

Sources of the new sets: `../assets/downloads/ambientcg-cover-2026-11-15/` (CC0, data/asset-provenance.json
`ambientcg-cover-2026-11-15`). Pack with the sets' folders added to the command above. Nothing reads layers 12-27 yet
(the land shader keeps its own rock and scree samplers until the shader phase). The pictures go to the store's ground
pack; the integrator pushes it.
