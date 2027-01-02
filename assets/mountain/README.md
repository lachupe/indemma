# Mountain surface textures (poc/mountain-surface, 2026-10-21; integrated on terrain/mountain-surface)

The land reads nothing from this pack since PERF.62: its rock, scree and snow are the ground arrays' own `rock`, `scree`
and `snow` layers (`assets/ground/`, the same Rock030, Gravel040 and Snow006 sets), four texture inputs fewer in every
land shader. The rock, scree and normal pictures below are still read by the ways' pieces, the rock masses and the
cave stones' pack tool; `snow_normal.png` has no reader left.

| File | Made from | Channels |
| --- | --- | --- |
| `rock_albedo_height.png` (1024) | ambientCG **Rock030** 1K-JPG: Color, Displacement | rgb colour as authored (sRGB), a height |
| `scree_albedo_height.png` (512) | ambientCG **Gravel040** 1K-JPG: Color, Displacement | rgb colour, a height |
| `mountain_normals.png` (1024) | Rock030 NormalGL (rg), Gravel040 NormalGL (ba) | x, y of each; z rebuilt in the shader |
| `snow_normal.png` (512) | ambientCG **Snow006** 1K-JPG: NormalGL, Displacement | rg normal x, y; b height |

Sources (fetched 2026-10-21; the originals, zips and previews kept in `../assets/downloads/ambientcg-mountain-2026-10-21/`):

- https://ambientcg.com/view?id=Rock030 (https://ambientcg.com/get?file=Rock030_1K-JPG.zip)
- https://ambientcg.com/view?id=Gravel040 (https://ambientcg.com/get?file=Gravel040_1K-JPG.zip)
- https://ambientcg.com/view?id=Snow006 (https://ambientcg.com/get?file=Snow006_1K-JPG.zip)

Licence: CC0 1.0 Universal (public domain), https://docs.ambientcg.com/license/ — free to use and redistribute, no
attribution required (credited here all the same; the user checks licensing). The packing script is the POC's own
(channels resized with Lanczos and merged; no other change).

The pictures and their `.import` files (7.5 MB) are not in git: they are the store's **mountain** pack (`packs/mountain`
in indemma-store, named in `data/store.json`; `tools/store.sh pull` puts them here; docs/setup.md "The packs"). This
README stays in git. Without the pack the land draws its old flat rock and snow and warns once
(`WorldTerrain.mountain_surface_maps()`).

## Cave stone: ice and hewn rock (caves/b9-ice-hewn-textures, 2026-11-30)

The user's pick of the CC0 candidates (2026-11-30, "use, implement"): **Ice001** for ice, **Rock050** for rock cut by hand and
for the tool marks laid over hand-cut named stone. Read alone by `RockSkin.STONE_MAPS` (`src/runtime/render/rock_skin.gd`); the
cave shell reads them as slices of `cave_stones_*` below ("ice" from the rooms' words, "hewn" from their hand-cut finish, and
the hewn slice as marks over hand-cut named stone when its words allow them).

| File | Made from | Channels |
| --- | --- | --- |
| `ice_albedo_height.png` (1024) | ambientCG **Ice001** 1K-JPG: Color, Displacement | rgb colour as authored (sRGB), a height |
| `ice_normals.png` (1024) | Ice001 NormalGL | rg normal x, y (z rebuilt in the shader); b 128, a 255 |
| `hewn_albedo_height.png` (1024) | ambientCG **Rock050** 1K-JPG: Color, Displacement | rgb colour, a height; the rock cut by hand and the marks over hand-cut named stone |
| `hewn_normals.png` (1024) | Rock050 NormalGL | rg normal x, y; b 128, a 255 |

Sources (fetched 2026-11-30; the zips, every map and the contact sheets kept in keep/downloads/cc0-ice-hewn-2026-11-30/, PROVENANCE.md there):

- https://ambientcg.com/view?id=Ice001 (https://ambientcg.com/get?file=Ice001_1K-JPG.zip)
- https://ambientcg.com/view?id=Rock050 (https://ambientcg.com/get?file=Rock050_1K-JPG.zip)

Licence: CC0 1.0 Universal, as the files above. Made again by `python3 tools/pack_cave_stone.py` (channels merged only, no other change; the hewn slice is the rock cut by hand and the mark picture).

## Cave stone: earth and mud (FEAT.453 B, 2026-12-01)

Picked by look by the Caves session from eight ambientCG Ground candidates (keep/downloads/cc0-cave-earth-2026-12-01, PROVENANCE.md):
**Ground103** for packed earth (the Troll Warrens' "hard dirt"), **Ground051** for mud and clay (the Road to Tharbad's burrows). The cave
shell draws them where a room's words dig it through earth (`bake/cave_shell/tone.py` `ground_of_text()`). Packed by
`tools/pack_cave_stone.py` as the stones above.

## Cave surfaces of a tree: wood, bark and web (FEAT.453 step 7, 2026-12-01)

Picked by look by the Caves session from ten ambientCG Bark and Wood candidates (keep/downloads/cc0-cave-wood-2026-12-01, PROVENANCE.md):
**Wood062**, a dark rough grain, for the hollow inside a trunk. The floor of the canopy's webbed tunnels ("bark") is our own picture of
branches laid over each other and matted with web, at a person's size over the shader's 13 m (`tools/blender/make_woven_boughs.py`, kept in
keep/downloads/made-woven-boughs-2026-12-24; FEAT.761); before it was Bark001, a close-up of one trunk. The web is drawn by `tools/pack_cave_stone.py` (`web_maps()`: fine strands over a haze of silk, the
same on every run); no CC0 set holds woven web. The shell draws them where a room's words make it a tree's hollow
(`bake/cave_shell/tone.py` `trees_of_frame()`), in their pictures' own colour (the shader's `STONE_OWN`), not the land's rock.

## Cave rock: granite, marble and basalt (FEAT.453 step 3, 2026-12-16)

Picked by look from eighteen ambientCG candidates (keep/downloads/cc0-cave-rock-2026-12-16, PROVENANCE.md). ambientCG's Granite sets
are polished countertops with a flat displacement and its rough Rock sets carry no speckle, so **granite** takes **Granite005A**'s
light and dark at reduced contrast, its colour taken out, laid on a dark neutral grey near `#5a5b5e`, over **Rock028**'s relief
and normals (Rock030 is already the land's rock), all repeated 2 x 2 in the slice with height and normals so its grain is half as
large; its row in `STONE_TONE` states colour, repeats and contrast as the `FROM_GROUND` rows do. **Marble012**, white with grey
veins, for Moria's "white marble"; **Rock035**, a dark blue-black rough rock, for basalt. The shell draws them where a room's words
name the rock its hollow is made of (`bake/cave_shell/tone.py` `rock_of_text()`), in their pictures' own colour (`STONE_OWN`); basalt
left natural or dug rough stands in hexagonal columns (`bake/cave_shell/field.py` form `columnar`, `column_ribs()`).

They are not kept alone: they are slices of the cave shell's two texture arrays, which hold every cave surface stacked top to
bottom, a 1024 slice each in `bake/cave_shell/tone.py` `LAYERS`' order (the land's rock, ice, hewn, earth, mud, wood, bark, web, granite, marble,
basalt, limestone, chalk, sandstone, slate, obsidian, rust), imported as `2d_array_texture` (17 vertical slices) and read whole by `CaveShellDraw.CAVE_STONES` (each point of the shell takes its room's
surface, `layers_at()`). Without them the shell is the palette's flat colour.

| File | Made from | Channels |
| --- | --- | --- |
| `cave_stones_albedo_height.png` (1024 x 17408) | rock_albedo_height.png, Ice001, Rock050, **Ground103**, **Ground051**, **Wood062**, **WovenBoughs** (Color, Displacement), the drawn web, **Granite005A** (Color) and **Rock028** (Displacement) as a dark neutral grey repeated 2 x 2, **Marble012**, **Rock035**, then the ground pack's Rock051 (limestone, chalk, sandstone, slate) and Rock035 (obsidian) turned to their rocks' colours, then **Rust002** | rgb colour, a height |
| `cave_stones_normals.png` (1024 x 17408) | mountain_normals.png, the NormalGL maps (granite's from Rock028, repeated 2 x 2), the web's, the ground pack's and Rust002's | rg normal x, y; b 128, a 255 |

## Cave surface: rusted metal (MAPEDIT.1837, 2026-12-31)

Picked by look from ambientCG's Rust001 to Rust010 (keep/downloads/cc0-cave-rust-2026-12-31, PROVENANCE.md): **Rust002**, dark, flaking and even,
with no grid where it repeats. The shell draws it where a room's words make its walls of rusted metal (`bake/cave_shell/tone.py`
`hollow_of_text()`): the Tube under Tharbad. CC0 1.0 (https://ambientcg.com/view?id=Rust002). Packed by `tools/pack_cave_stone.py` as the stones above.

## Cave rock: limestone, chalk, sandstone, slate and obsidian (FEAT.453 step 4, 2026-12-17)

No new download: `tools/pack_cave_stone.py` (`FROM_GROUND`) takes the store's ground pack's layered rock (**Rock051**, the land's
sandstone, limestone and slate families) and its dark rock (**Rock035**), keeps each picture's light and dark and its relief, and lays it
over the rock's own colour: limestone a pale grey-buff, chalk near white, sandstone a warm tan, slate (and shale) a blue-grey at twice
the beds' fineness, obsidian near black (drawn glossy: the shader's `STONE_SMOOTH`). Stand-ins until a picture of each is chosen:
obsidian needs a glassy picture with conchoidal fractures, chalk a soft white one without Rock051's beds, slate one split along its
cleavage.
