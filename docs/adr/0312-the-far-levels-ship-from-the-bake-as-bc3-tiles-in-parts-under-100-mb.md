# 0312 — The far levels ship from the bake as BC3 tiles in parts under 100 MB
Status: accepted
Date: 2026-12-10   Decided by: the user (the split, Mobile, far discovery); the land shader session (the pixel format)
Tags: bake, release, shaders, perf, store   Tickets: PERF.62

## The user's words
> simplify the shader as much as possible and precalculate part or whole textures in bakin as much as possible? TO either be compatible with 16 textures limitations or offer a compatibility mode.

Asked whether to ship all three far levels (~160 MB), only the 8- and 32-unit levels, or the 2-unit level as colour only:

> 160,but split in files under 100mb?

Asked whether the shipped far land (drawn once, the same for every player) should show roads and room grounds of
unvisited rooms (2026-12-10):

> We can show some big distant features. Like seeing where the road goes, where the mountain is etc. We should not see every single detail of the room - is it a forest, is it a canyon. On the othe rhand real immersion should be FPS play or TPS play, not high view. So, what is easier, what is cheaper?

Told that terrain, cover and water show far already regardless of discovery, that only unvisited roads and room ground
tints would newly show (1-2 texel lines and smudges past about 256 units), and that discovery in the far levels needs a
second shipped layer and one more input:

> I think its ok, lets try the cheaper solution

Asked how Mobile should draw the near land, given its 10-bit 3D target (convert in the copy, ship the levels only, or a
fourth shipped level), the user first said (2026-12-10):

> Let me first see, ship as it is, or show me screenshots right now

and after the pictures of Mobile with Land detail off against medium (a steep face):

> Looks good to me, i do not recognise the difference

## Context
The game draws its three far levels (2, 8 and 32 units a texel; three passes each: colour, bump and water, cover) in
play. Piece A of the land shader work (`<storage>/bake-model/switch/LAND-16-DESIGN.md`) draws them once in the bake
instead, so the placer reads them from the release and the full land shader stops being a drawn program.

## Decision
- All three far levels, three passes each, ship from the bake. The file is split into parts each under 100 MB:
  `far_levels.0.bin` .. `far_levels.3.bin`, a fixed count so the manifest's table of outputs stays fixed; each part is
  filled to under 95,000,000 bytes in (level, south, east) order and a bake whose tiles do not fit fails with one line.
- The files are binary alone, nothing about them in `world.json` (the game reads only binary, 2026-12-10): the game
  opens the parts by their fixed names. Each part: a head (`FARL`, version, its place, the count of parts, the count of
  levels, the count of tiles), part 0 alone with the level table (`texel` units a texel, `tile` texels a tile side,
  `passes`, `apron` texels), then a directory (level, tile east, tile south, offset, length), then the tiles. Tiles are
  keyed in absolute world units, tile = floor(units / (texel x tile texels)); a tile with no land is absent.
- A tile is its passes' pixels one after another, each pass BC3 (DXT5) blocks, the whole deflated. Readers:
  `bake/far_levels_file.py` (the bake) and `FarLevelsFile` (`src/runtime/world/far_levels_file.gd`, the game); a rule
  test holds them to one synthetic file (`tests/far_levels_file_smoke.gd`, `tests/test_far_levels_file.py`).
- The far levels are discovery-free: every room is drawn as visited but the secret rooms and the rooms behind a secret
  way (room rows' `b`, feet's `hidden`), which are drawn as plain land (`GroundSight.far()`). The near levels follow
  live discovery as before. With Discovery off the near levels draw the secret rooms and the far levels still hide them,
  so their ground appears at the near/far line: accepted, the user's "cheaper solution" (review F8).
- The harness binds the producer through the one binder the game uses (`LandBind`, `src/shared/map/land_bind.gd`); the
  view state it fixes is `LandTable.FAR_SET` / `FAR_GLOBALS` (`bake/land_table.py` and its GDScript twin).
- Mobile keeps LandBake for the near levels as it is; its marsh and mountain shares are read from the maps
  (`LAND_SHARES_FROM_MAPS`) because its target cannot hold them in the alpha. The packed-bytes record stays P3 (no
  visible effect found). Forward+ reads the shares from the levels; Land detail off and Compatibility draw the placer
  from the shipped far levels alone; the full land shader is deleted.
- The land's other inputs are baked too: `land_inputs.bin` (country, the regions' rock, owned cells, plate cuts, the
  palette) and `room_rows.bin`, read by `LandInputsFile` and `RoomRowsFile`; the runtime builders are deleted.
- The encoder is `bake/bc3.py`, integer arithmetic only, so a tile encodes to the same bytes on every machine.

## Why
BC3 is one byte a texel with four channels: the alpha holds marsh and mountain shares beside each pass's colour, and
the size is the ~160 MB the user accepted. Vulkan (Forward+ and Mobile) and desktop OpenGL (Compatibility) upload
S3TC/BC blocks as they are; where a renderer does not, `Image.decompress()` decodes them on the CPU. BC7 would look
better at the same size but needs an encoder the bake does not have; an integer BC3 encoder is short and pinned.
The 100 MB bound is the user's.

## Consequences
- BC3 keeps colour to its 5:6:5 endpoints and four steps a block: a small look change against today's in-play
  levels, judged with piece A's picture pair.
- The far step (`bake/far_levels.py`, fact `land.far_texels`) writes these files; the store keeps the drawn tiles
  and the encoded ones as their own pieces.
- Only a machine with `FAR_TILES=on` (machine.conf) draws far tiles; `bake/release.sh --run` refuses before its first
  step where it is off, so no release or trial ends at step 8f without far levels. A world folder without them is not
  playable: `FarLevelsWindow.open` says so in one error line naming the writer, and `bake/tools/verify.py` fails it.
- The drawn tiles are recorded as far as the harness got: a run that stops keeps them, and the rerun draws the rest.

## 2026-12-10: the far levels ship with their mips (far file version 3)
Asked whether to add mipmaps to the far land (+33%, about 160 -> 213 MB), the user:

> I think i already said yes

and the rule on size stands: "160,but split in files under 100mb?" (each part under 95,000,000 bytes).

- The bake writes each pass's mip chain after its full-size picture (file version 3; version 2 is gone, not read).
  Mip k is `side >> k` texels a side, stored in whole BC3 blocks (`ceil(side / 4)` a row, the texels past the side an
  edge copy); a pass is its mips one after another. The level table gives each level's `mips`.
- The chain stops at the last mip where the apron is still a whole texel on each side (`far_levels_file.mips_of`):
  with the 4-texel apron 264 -> 132 -> 66, mip 2 (apron 1); a mip 3 would average texels of two tiles. The rule lives in
  one place; the file records the count, the game reads it from there (`FarLevelsFile.Level.mips`), and the
  placer clamps its `textureLod` to `far_lod_last`, bound from the file.
- Each mip is the 2 x 2 box of the one above, `(sum + 2) // 4` on the stored bytes, every channel alike, before the
  pinned integer encoder (`bake/far_packed.py`). Not in linear light: the placer reads these textures without
  `source_color` and blends them, the near levels and the sea in the bytes' own (sRGB) space, and the GPU's bilinear
  between texels of mip 0 averages those bytes; a linear-light mip would brighten the land at the mip step against the
  texels beside it. Passes 1 and 2 (bump, water, country share, cover) are data, not light, and their alpha (marsh and
  country shares) averages as it is.
- Godot's `Image` takes a whole chain to 1 x 1: the reader appends the tail past the file's last mip as zero blocks,
  which the placer never reads (its level is clamped). Mips made in the game were refused: the export templates cannot
  compress S3TC at run time, and uncompressed mips would take the far array from about 16 to about 84 MB of video
  memory.
- The packed tiles' record keys the format version and the mip rule, the drawn tiles' record neither: a store of
  version-2 pieces re-packs every tile and redraws none.
- Size: a pass grows by (33^2 + 17^2) / 66^2 blocks, +32%: about 211 MB in the four parts, the far array about 21 MB
  of video memory.

## Sources
PERF.62; `<storage>/bake-model/switch/LAND-16-DESIGN.md` ("A, sized", "A, decided"); `BRIEF-A-1210.md`.
