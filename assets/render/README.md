# Offline palette detail atlas (`PERF.313`)

`palette_detail.png` is a `256×2304` lossless RGB strip imported by Godot as a 9-layer `CompressedTexture2DArray` with mipmaps (`palette_detail.png.import`) and bound globally at startup in `project.godot` (`[shader_globals]` `palette_detail`).

It replaces procedural `detail_noise()` / `detail_hash()` evaluation inside `surface_detail()` and `gloss_grain()` in `src/runtime/world/shaders/palette.gdshaderinc`, cutting 53–80% of SIMD8 instructions across all 17 `palette*` shaders. Do **not** add `detail_noise()` or `detail_hash()` calls back into `surface_detail()` (`tests/test_palette_detail_atlas.py` forbids them).

## Current layers

Generated deterministically by `tools/palette_detail_atlas.py` (neutral multiplier `1.0` = `128`, decoded as `tex * (255.0 / 128.0)`):

| Layer | `detail_kind` | Constant (`palette.gd`) | Channels |
|---:|---:|---|---|
| 0 | 1 | `DETAIL_ROCK` | `R` grain+crack (`×128`), `G` strata offset (`0.5 + strata×0.1`), `B` gloss grain (`0..1`) |
| 1 | 2 | `DETAIL_THATCH` | `RGB` thatch shade (`×128`) |
| 2 | 3 | `DETAIL_SHINGLES` | `RGB` shingle shade (`×128`) |
| 3 | 4 | `DETAIL_SLATE` | `RGB` slate shade + cool/warm cast (`×128`) |
| 4 | 5 | `DETAIL_PAVING` | `R` plain stone grain (`×128`), `G` flagstones (`×128`), `B` unused (`128`) |
| 5 | 7 | `DETAIL_TIMBER` | `RGB` wood fiber shade (`×128`) |
| 6 | 8 | `DETAIL_MASONRY` | `R` block tone+micro (`×128`), `G` mortar mask (`0..1`), `B` unused (`128`) |
| 7 | 9 | `DETAIL_ASHLAR` | `RGB` Rivendell dressed ashlar (`×128`) |
| 8 | 10 | `DETAIL_RUIN_ASHLAR` | `RGB` Rivendell ruined ashlar (`×128`) |

Foliage, tuft, and cutout shaders (`palette_canopy`, `palette_leaf_cards`, `palette_bush_cards`, `palette_cutout`, `tuft`) define `PALETTE_NO_DETAIL` and skip `surface_detail()` and `palette_detail` completely.

## How to add a new detail texture layer

1. Add a periodic `256×256` generator function `make_<name>(u, v)` to `build_atlas()` in `tools/palette_detail_atlas.py` and increment `LAYERS`.
2. Regenerate the strip: `python3 tools/palette_detail_atlas.py`.
3. Bump `slices/vertical` in `assets/render/palette_detail.png.import` and reimport with Godot (`--headless --import --quit`) so `.import` stays in sync.
4. Add the `DETAIL_*` constant in `src/runtime/ground/palette.gd`, add the UV/layer case in `surface_detail()` in `src/runtime/world/shaders/palette.gdshaderinc`, and update the expected layer count in `tests/variance_smoke.gd`.
5. Run `python3 -m unittest tests/test_palette_detail_atlas.py tests/test_shader_inputs.py`.
