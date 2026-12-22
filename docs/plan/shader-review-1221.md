---
status: current
checked: 2026-12-21
---
# Shader review, 2026-12-21

Evidence for the [Shaders track](shader-track.md). The user, 2026-12-21: "Review all shaders used in the project. Analyse
shader compilation, warm-up, initial startup. Search for bugs, inefficiencies. and issues. Search for problems with
compilation for old and outdated hardware. search for possibilities to improve design, visuals."

Read from the code and from existing logs. No GPU run was made: every gain is an estimate until its step measures it.
Two readers split the files; an adviser then checked the main claims and corrected W2, H3, S2, P2, H1 and W5.

# Part 1: models, houses, water, sky, effects, land, warm-up

Read at 7867ce93a4 (shaders identical on origin/main f8f05de054). 60 shader files, 51 includes, 11,896 lines.
CONFIRMED = read in the code or in a log. PLAUSIBLE = needs a run. No Godot run was made for this review.

## Warm-up and start

### W1 · House shaders are in no warm-up · bug · high · CONFIRMED
src/runtime/render/warm_materials.gd:6 FOLDERS lists the two world shader folders, not src/runtime/houses/shaders.
data/render/warm_kinds.json holds no house shader. The census check for unheld files (tools/warm_kinds_census.gd:345) uses
the same list, so it cannot see the gap. Logs of 2026-12-19 to 21 say "drawn but not held: house_relief / house_wall" on
formats 7, 15, 39. These are the walls and roofs of Bree: they compile in play. Fix: one source of folders (every
.gdshader under src/), the house owners declare warm_drawn(), the census fails on any spatial file unheld or not excused.

### W2 · A pass without a stamp spends a fixed 1.5 s after every marker · cost · high · CONFIRMED (cause read, sizes logged)
src/runtime/render/compile_wait.gd _compiled() uses WorkerClock.compiled() (CLEAR_MS 1500) unless warm_start; every batch
waits one marker. Log 2026-12-21 01:37 on warm caches without a stamp: 1134 pipelines, 62.7 s, of it quiet 48.2 s over 27
markers (1.8 s each), marker 0.6 s, bound 1.6 s. Cold: 1220 pipelines, 190-201 s, quiet 98-103 s, marker 81-92 s.
Other work on the same worker threads (the model stage) also keeps compiled() false.
Fix (corrected by the adviser): keep binding and showing batch by batch; a finished marker alone opens the next batch, as
the warm path already does (_overlaps()); ask compiled() once, after the last batch is shown and the models are loaded.
Binding everything first and showing it at the end is the pattern the Intel hang of 2026-10-02 is recorded under: not that.
WorkerClock.through() is no proof on a cold pass: a thread blocked in the driver reads as a break. Off Linux the clocks
cannot be read, so there compiled() is true at once and only settle_ms (100 to 5000 ms) stands in.

### W3 · A start proven warm still has a 3.4-6.3 s frame and 20-62 s (once 107 s) of tail in play · cost · high · CONFIRMED (logs)
"proven warm by its stamp": longest frame 3405-6329 ms ("the first view shown", "the view's first frames"), then 961-1001 pipelines
in 20-107 s after the view, paused 0-21 s. The frame's content is not known: it may be room building, not shaders.

### W4 · Compatibility warms shaders it can never draw · old hardware · high · CONFIRMED (read)
map_explorer.gd:505 gives MapLighting WarmMaterials.all(): every spatial file. On Compatibility that includes
world_terrain_bake (about 3,500 lines, 114 texture reads; LandBake needs a RenderingDevice, land_bake.gd:189), the lit land
and both SSR waters (always off there, graphics_settings.gd:390, 454). No filter by feature or renderer, 4 rows each,
under a 20 s cap. The one OpenGL crash on record (FIX.996) died in the AMD driver's shader translator; the shader is not
named, so this is a candidate, not the cause. Fix: the same pick() by feature and renderer as the other path.

### W5 · About 5 pipelines a kind; effects multiply by mesh format · cost · medium · CONFIRMED (counts)
hover_rim is held on 19 vertex formats, ice_coat 15, spirit and body_shell 7 each: 48 of 216 kinds for four overlays
that read only position and normal. Fix idea: one overlay format. (Warming them after entry would contradict ADR 0419.) Saving about 5 pipelines a kind.

### W6 · The adapter table does not know VRAM or common 2014-2017 cards · old hardware · medium · CONFIRMED (read)
data/render/adapter_rules.json: GTX 9xx/10xx and RX 4xx/5xx fall to "otherwise": Forward+ balanced. A 2 GB GTX 960 or 1050
gets the same as an 8 GB card.

### W7 · Faded pieces draw with pipelines nobody compiled · bug · high · CONFIRMED (read in the engine), size PLAUSIBLE

Found 2026-12-21 by the track's lead, checked by the step 1 adviser. A surface's pipelines are generated once, when its
cache is made, and hold the alpha-pass colour variants only if the instance fades at that moment: `uses_transparent =
uses_alpha_pass || uses_fade` (render_forward_clustered.cpp:4818-4831, threshold 0.999 at :49). `set_transparency()` and
`set_fade_range()` mark nothing dirty (renderer_geometry_instance.cpp:96-111). A piece faded after it stands
(body_fade.gd:58, rig_pool.gd:216, container_view.gd:66, combat_tethers.gd:106) is drawn in the alpha list with a key never
queued: its ubershader compiles at the draw, with a wait. A piece given a fade range before its first draw
(`DrawReach.small`, draw_reach.gd:117-119) queues those variants in play, in the background. The warm-up's stage pieces
never fade, so no alpha-pass variant is held. Mobile has no fade pass (render_forward_mobile.cpp:2312-2319, 3444).
Fix: step 1 (PERF.126), the warm-up's stage pieces drawn faded on Forward+, kept if the cold pass costs under a tenth more.

### Known, not refiled
PERF.159 125k engine errors in the warm-up (mip 5); FIX.1183 flake; FEAT.422 progress; PERF.143 fresh materials.

## Models (palette family)

### P1 · Roughness grain is computed for every pixel at every distance · cost, visual · high · CONFIRMED
palette.gdshaderinc palette_pbr(): two detail_noise() (16 integer hashes) first, with no distance or footprint fade, on every
opaque model pixel, also where the result scales by 0.12. surface_detail() beside it does fade. Far pixels sample noise far
under a pixel: roughness flickers, seen as sparkle on wet or slate surfaces. Fix: the same near/pixel fade, skip when 0.

### P2 · Every model shader can discard · cost · medium · CONFIRMED (read), size PLAUSIBLE
25 of 60 shaders discard, among them palette, floors, land, house walls. The sight cone is off (radius 0) in most views, but
the compiled shader still carries discard, which costs early depth and runs the fragment stage in shadow and depth passes.
Mobile has no depth pre-pass, so the loss there is smaller. A discard-free variant doubles the palette's pipelines: only
if a measurement asks for it.

### P3 · Rain, roughness and specular exist in 2 of 8 model shaders · visual · medium · CONFIRMED
palette_pbr() is called by palette_opaque and palette_both only. Canopy, cutout, fade, way_piece, rock_mass, cave top keep
constants (0.94 / 0.15). In rain walls turn dark and glossy while rocks, steps and trees stay dry, and a wall that fades
changes its gloss in one frame. Fix: one surface function all call.

### P4 · Cut-out leaves thin with distance · visual · low · PLAUSIBLE
palette_cutout: fixed alpha scissor on mipmapped alpha, no coverage correction.

### P5 · The 4x4 dither table is a local array in three places · old hardware · low · CONFIRMED (code), effect PLAUSIBLE
palette, palette_canopy, cave_shell_top build int pattern[16] inside the function. A const or arithmetic Bayer avoids it.

### P6 · Cut-aways also cut the shadow · visual · low · PLAUSIBLE
No shader reads IN_SHADOW_PASS: sight cone, canopy opening and house cut discard in the shadow pass too, so the light on the
ground may change as the camera turns. May be wanted for readability: ask with a picture.

## Houses

### H1 · Walls read 18 array texels a pixel at any distance · cost · high · CONFIRMED
house_relief.gdshaderinc: three projections x (4 parallax + 1 albedo + 1 normal), anisotropic, for walls that mostly face
one axis (weight pow 4, the other two near 0). No distance fade, not behind ground_fine, same on Minimum and Mobile.
Roofs take 6 reads on the pitch. Fix: skip projections under a small weight (textureGrad, as the branch is per pixel), parallax only near (rock_parallax_share), off on low presets. 6 reads or 2.

### H2 · Sine hash on world coordinates · bug · medium · CONFIRMED (code), look PLAUSIBLE
hs_hash fract(sin(dot)) with world position x 7.3 x 2.3: large arguments differ by GPU and repeat in blocks. The same
hash is copied in palette (cover_hash), opening_dark, fire, horizon_relief. palette's own text says it repeats when large.
hash_noise.gdshaderinc has the integer hash already. Also 5 copies of the value noise around it.

### H3 · Instance uniforms on every house piece · bug risk · medium · CONFIRMED (code), overflow PLAUSIBLE
house_cutaway, house_shade, house_age (+2 on fades). The engine gives 16 slots to every instance whose shader has any
instance uniform, however many, so all such pieces together stop at 4,096 (FIX.1282, palette's cut_y); houses are rolled out city by city. No check forbids it for shaders drawn in numbers.

### H4 · Window bars have no filtering · visual · medium · CONFIRMED
window_glow.gdshader: step() edges, lead bars 1.2 % of the pane. They shimmer at street distance. house_relief's boards
already do it right with fwidth.

## Water, sky, effects

### S1 · Volumetric clouds: up to 30 steps x 3 densities x 5-6 reads, implicit mip in a loop · cost, bug · medium · CONFIRMED · RETIRED
Retired: the volumetric clouds were removed by the user's decision (ADR 0527, FEAT.723); nothing left to fix.
sky_dome.gdshaderinc volume_clouds(): texture() after a break in a loop has undefined derivatives. Up to ~540 reads a
half-res pixel. Fix: textureLod, the light steps read a cheap density, fewer steps with the dither already there.

### S2 · The sky's reflection map is redrawn whenever the clouds drift · cost · low · PLAUSIBLE
sky_dome.gd:93: PROCESS_MODE_QUALITY, 32 px; cloud_offset changes every frame. Natural land lighting reads it
(map_lighting.gd apply_land_light()); with Map lighting nothing does. Small map, size not measured. Try INCREMENTAL.

### S3 · Sea waves have no footprint filter · visual · medium · CONFIRMED (code)
water.gdshaderinc sea_waves(): wavelengths 3.9-17.6 units drawn to the horizon (sea_surround, water_reach). Aliases far off.

### S4 · Water has no sun glint and no refraction · visual idea · CONFIRMED (code)
water_reach: ROUGHNESS 0.6, SPECULAR 0.2, constant sky colour. With SSR on, the screen copy is already paid for: refraction
is one more read there.

### S5 · smoothstep with reversed edges · bug · low · CONFIRMED
water_ssr.gdshaderinc:54 and world_terrain_body.gdshaderinc:215. Undefined by the GLSL text, works on common drivers.

## Land

The land is in good order: 16-input rule kept, ceilings empty, small sampled shader, derivatives guarded.
### L1 · cave_shell_top is the widest interface · old hardware · medium · PLAUSIBLE
9 varyings, 30 components, before the engine's own. OpenGL 3.3 promises 60 components a fragment stage. Nothing counts this.
16 weights a pixel through two loops and an indexed local array, up to 40 box tests before any work.
### L2 · No count of varyings, discards, instance uniforms or reads in the gate
tools/shader_inputs.py counts texture inputs only. The same reader can count these.

## The picture as a whole
### V1 · The game has no anti-aliasing at all · visual · high · CONFIRMED
No MSAA, TAA, FXAA or SMAA is set in src/ or project.godot, and Graphics offers none. PERF.132 measured FXAA and
debanding as free of pipeline compiles; MSAA adds 77, TAA 50 to 181.
### V2 · Debanding is off · visual · low · CONFIRMED
No use_debanding: night sky and fog gradients can band on 8-bit screens.

## Checked and fine
exit_line's projection, water depth reconstruction for the three renderers, SSR loop bounds, land_near codec bit widths,
fx additive shaders, colour_space round trip, far tile addressing, mapped_normal without tangents, time rollover.
grid.gdshaderinc is included nowhere.

# Part 2: floors, roads, covers

Read in full: terrain_body, terrain, terrain_land, frame_soil, tuft_sink, loose_stones, shell_cells, road_stones, road_surface, road_wear, road_line,
cover_ground, cover_codecs, ground_cover, ground_surface, ground_pictures, ground_field, edge_wander, hash_noise. Nothing was run on a GPU.
CONFIRMED = seen in the code (and in its caller). Frame times are nowhere measured here; counts are read off the code.
"TB" = src/runtime/world/shaders/terrain_body.gdshaderinc, "S/" = src/shared/world/shaders/.

## Bugs

### F1 · pow() of a negative number on every river bank · bug · high · CONFIRMED (the visible effect needs a run)
TB:2047 — `exp(-pow((margin - 0.35) * 3.0, 2.0))`. `margin` is under 0.35 everywhere on the bank and at the waterline, so the base is negative; GLSL leaves pow(x, y) undefined for x < 0. If a driver returns NaN it goes through `lap` -> `foam` -> `water` -> `ground` -> ALBEDO, for every bank pixel of a river room. A compiler that folds pow(x, 2.0) to x*x hides it, so one machine looking right proves nothing.
Fix: `float lap_at = (margin - 0.35) * 3.0; exp(-lap_at * lap_at)`.
Prove: off-screen picture of one river room on each renderer and on the Mac (MoltenVK), looking for black/NaN pixels; a contract test forbidding `pow(` with a constant 2.0 to 4.0 exponent covers the class.

### F2 · Stones' relief, gloss and stone picture carry on over blended grass; a neighbour's paving has none · bug · medium · CONFIRMED
TB:1890, 1258, 2180, 2298, 2255 — land_blend() blends only colour, wet and rocky. `street_relief` stays the room's own at full strength where the blend has given the point to the neighbour, and the neighbour's relief is dropped (`beside_relief`). So on a paved or rocky room's edge, grass is drawn with flagstone normals, crown gloss (`crowns`, `polish`) and the granite picture (`weights.z`, TB:2200); in the grass room beside it the paving that comes over has no relief at all. The line of relief is therefore the straight side of the room while the colour's line wanders.
Fix: let land_blend() sum relief (vec3) and material weights with the same `w` as colour, and use those after it.
Prove: near picture of a CITY street beside a FIELD room with Fine ground on, before and after.

### F3 · Rooms paved in different stone are "the same ground", so they meet on a ruled line · bug · medium · CONFIRMED logic, PLAUSIBLE how many rooms
bake/room_rules/room_facts/water.py:29-41 gives flags, cobbles, broken paving and elven/dwarven paving the one blend kind PAVING (3); TB:1400 then compares only kind, marsh share and colour. Two such rooms with the same CITY colour come out `same`, so no blend is worked out and each draws its own `floor_kind` / `culture_floor` to the side. With different colours it is worse: TB:586-593 draws the neighbour's ground with THIS room's `culture_floor`, since that is a uniform of the room.
Fix: put the look (floor kind and people) in the cell's ground record (`a` has room, or an int array beside it), and make land() take it as an argument.
Prove: count of open CITY neighbours with unlike floor_kind/culture; picture of one pair.

### F4 · Derivatives taken after a discard and inside per-pixel branches · bug · medium · CONFIRMED (rule broken); the visible effect needs a run
GLSL leaves derivatives undefined there; the project's own rule is docs/current/performance.md:320.
- TB:1572 `fwidth(p)` comes after the discard at TB:1568. `pixel` drives every filter in the shader, so the undefined quads are those along the floor's cut edge.
- TB:2184-2185 `dFdx(p)`, `dFdy(p)` after the second discard (TB:2135).
- TB:587 `texture(culture_floor_picture, ...)` picks its mip implicitly, and land() is also called from land_blend()'s loop after `continue`s (TB:1239-1259).
- sea_noise.gdshaderinc:3 takes dFdx/dFdy inside `if (sea > 0.001)` (TB:2014-2018).
- S/road_wear.gdshaderinc:57-60, 85-86, 172-174 (texture()), 203 (fwidth) and 131-134 (dFdx), all behind per-pixel returns or branches in the land bake.
Fix: compute `dx`, `dy`, `pixel` as the first lines of fragment() and pass them; textureGrad() with them for the picture and the sea; in road_wear pass the `gp.dx/dy` already held.
Prove: rg for dFdx/fwidth/texture( after the first discard; close picture of the cut edge.

### F5 · Dwarven floors use the sine hash the project removed · bug · medium · CONFIRMED (cross-variant difference simulated)
TB:378-380 `fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453)`, used for slab height bands, widths, offsets, tones and chips (TB:384-425, 452-491). In TB:381 `p` is the map position, so ids reach the thousands and sin() is fed 1e5 to 2e6 radians, where a float's step is up to 0.125. TB:230-237 records this very fault on the plains ("room-sized squares") and the rule: hash whole numbers. A float32 simulation with and without fused multiply-add changed the hash by more than 0.05 for about 8 % of random slabs; a differing sin() changes far more. Different layout, not only tone, can follow (hb, width, offset).
Fix: replace dw_hash() by cell_hash(ivec2(...)) with small whole salts, delete dw_hash.
Prove: tests forbid `fract(sin(` in the tree; picture of two adjoining dwarven rooms on Vulkan and OpenGL.

### F6 · Detail noise is filtered at the wrong scale · bug · medium · CONFIRMED
road_fbm(p, pixel) (TB:252) fades an octave by `scale * pixel`, which holds only if `pixel` is multiplied by the same factor as `p`. rock_floor() does that (TB:548-563); the others do not: TB:288 (x9), 318 (x1.7), 322 (x2.3), 323 (x6.5), 354 (x3), 599 and 673 (x2.5), 617 (x9 across a plank), 641 (x3), 2124 (x1.6). Example: at pixel 0.1 the first octave of `p * 9.0` has a cell of 0.11, about one pixel, and should be gone (9 * 0.1 = 0.9 > 0.7) but is kept in full with the next one. Result: shimmer at middle distance on roads, planks, sand, streets, plus one to three needless octaves a call.
Fix: make the scale an argument, `road_fbm(p, k, offset, pixel)`, so no caller can pass the two apart.
Prove: two pictures half a pixel apart, difference image, road at zoom 60 to 150.

### F7 · Weight of dropped cover layers still divides the colour, so mixed ground comes out dark · bug · medium · CONFIRMED (land bake)
S/cover_ground.gdshaderinc:57-73 keeps three layers; a fourth is dropped but `m.hold += w` still counts it. cover_flat() (line 340) divides the three by `m.hold`, so 20 % in a fourth layer gives a colour 20 % too dark. It feeds `gp.light` (S/ground_surface.gdshaderinc:58, 86), which roads, pools and kerbs are held to, and the whole ground where the pictures are off or on Compatibility. Which layer is dropped is first come, not least weight, and the corner order changes at each field cell, so it can also step on the field's grid.
Fix: accumulate `kept` with the three weights and divide by it; when full, replace the lightest slot if the new weight is larger.
Prove: CPU mirror of cover_add over the baked field: share of points with a fourth layer and the brightness error.

### F8 · Parallax's first step snaps to no offset · bug · low · CONFIRMED
S/road_stones.gdshaderinc:461-469 — `prev_gap` starts at 0, but the gap at t = 0 is `height - 1`, negative. A hit in step 1 gives k = 0 / 1e-5 = 0, the untouched point; just past that height the result jumps to a full step. That is a contour round every crown at height 1 - 1/16 (1 - 1/8 in the far half): the stripes the comment at line 481 fought with more steps.
Fix: start with `prev_gap = road_stone_height(xz, ...) - 1.0`. That may allow fewer steps than 16.
Prove: close picture of setts at a low angle.

### F9 · pow(x, 4.0) on a difference that can round below 0 · bug · low · PLAUSIBLE
TB:1240 and 1329 — `pow((reach - nearest) / soft, 4.0)`. `reach` is worked out a second time by another inlined copy; if the two copies round differently the nearest one gives a tiny negative base, the same undefined case as F1. Fix: `t * t` squared; also cheaper. Prove: covered by F1's contract test.

### F10 · Pixel size read off large map positions · bug · low · CONFIRMED arithmetic
TB:1532, 1572, 2184 — `fwidth(p)` with `p = map_origin + real`. At positions of 4096 to 8192 a float's step is 0.0005; in first person a pixel at the feet is about 0.002, so `pixel` and the picture's derivatives are off by up to a quarter and flicker between pixels. Fix: take them from `real` (the same derivative, small numbers). Prove: picture of `pixel` as colour in first person, far from the origin.

## Old hardware

### F11 · Vectors indexed by a variable, which the project forbids · old-hardware · low · CONFIRMED (rule), PLAUSIBLE (any failure)
performance.md:321 and TB:217-228 forbid it and give body_pick4(). Broken at TB:466 (`floor_walls[i]`, `from_side[i]`), 1507 (`depths[side]`), 1513, 1517, 2219, 2220 (`entry_half_widths`, `entry_centres`, `wall_grime_sides` by `edge`), S/cover_ground.gdshaderinc:80-83, 264-290, 373-383. An index into a stored vector need not compile to the refused instruction, so this may be harmless.
Fix: body_pick4(). Prove: search the compiled SPIR-V for OpVectorExtractDynamic.

### F12 · The stone function is written into the compiled land floor 27 times · old-hardware · high · CONFIRMED count, PLAUSIBLE gain
If every call is inlined: street_stones() is reached in LAND_FLOOR from built_floor() (cobbles, tiles, marble, broken, and land()'s paving = 5) at two sites (TB:1743, 1747), from land() at two (TB:1259, 1749) and from the road (TB:2158): 13 looks, each with two road_stone_at() (S/road_stones.gdshaderinc:371, 390), plus the march = 27. terrain.gdshader adds four built_floor() through OWN_BED (stream_sheet() three times, TB:2006): 33 looks, 67 copies. rock_floor() (11 five-octave fbm each) stands 6 times in the land floor. This is what a cold compile pays on every driver, and register pressure on Intel.
Fix: decide first, draw once. A function sets lay, scale, wear, colour and tint from the uniforms (street_lay() already holds half of it); one road_stones_look() call for floor or road; the same for rock. land_blend() takes the relief of F2 from the same single call. FIX.572 did this for the taps and the land's road.
Prove: INTEL_DEBUG=fs instruction and spill counts and cold compile time (last figures in TB:4: 22,207 and 40,348).

### F13 · The land floor still compiles the bottom of the sea · old-hardware · medium · CONFIRMED
TB:1727-1745 (`terrain_type == 7`) is not under `#ifndef LAND_FLOOR`. RoomFloor.lay() (src/shared/rooms/room_floor.gd) gives terrain_land only types under 4, and the only later change sets it to CITY (src/runtime/rooms/room_materials.gd dress_floor()), so the branch can never run there. It holds a whole copy of built_floor(): 5 of the 13 looks of F12 (27 stone copies would fall to 17).
Fix: an OWN_UNDERWATER macro, false on LAND_FLOOR, for TB:640, 1391, 1595, 1602, 1727, 1985. Smallest change with the largest cut in size.
Prove: as F12; pictures must be identical.

## Cost

### F14 · Most noise on a plain grass floor never reaches the picture · cost · high · CONFIRMED count, PLAUSIBLE ms
A grass room with no road, no other ground near and no weather pays about 13 value noises a pixel (four hashes each); 9 are thrown away:
- TB:2124-2125 `shoulder` (5 octaves) and `edge_wobble` (1): used only near a road, a street verge or a grimed wall.
- TB:1990 `cover_ice()` (2): used only times `icing * water_cover`.
- TB:1615 `soak` (1): used only by marsh ground in land_blend().
Fix: `shoulder` only if `nearest < 1.0 + pixel * 1.5` (its terms add up to under 0.9) or terrain_type is 3; ice only if `icing * water_cover > 0.0`; soak only if `blend_here || OWN_SHALLOWS`. The same picture to the bit.
Prove: render_probe --mode=igpu on open land (FIX.575's view), before and after.

### F15 · Parallax marches the whole room for a road that crosses it · cost · high · CONFIRMED
TB:1579-1590 runs before the road is known, and street_lay() (TB:1450) returns the road's stones for any room with a paved road. So every grass pixel within 30 units marches up to 16 stones of fieldstone (each 9 cells, about 22 hashes, 4 texture reads: up to about 350 hashes and 64 reads), and only pixels with `road > 0` use it. Applies with Fine ground on (off on the laptop preset).
Fix: road_line_field() first; march where the floor itself is stone or `nearest` is within the road's edge.
Prove: render_probe with Fine ground on a country room with a paved road.

### F16 · Rock floors pay 55 noises a pixel · cost · high · CONFIRMED count, PLAUSIBLE ms
TB:552-574 — 11 calls of 5-octave road_fbm (warp 2, broad, strata, grit, micro 2, and 4 more for the slope) plus 9 Voronoi cells of 2 hashes. All caves, tunnels and mountain rooms (terrain 2) and floor_kind 7. The slope is taken even where `detail_fade` is 0.
Fix: noise with its analytic slope (noise_d(), S/water.gdshaderinc:9, exists) saves the 4 slope calls; read `broad`, `warp`, `strata` from the noise texture already bound (sea_noise); skip slope, plates and grit when `detail_fade <= 0.0`.
Prove: render_probe in a cave room; pictures.

### F17 · Six extra stones per pixel even where their result is faded out · cost · high · CONFIRMED
S/road_stones.gdshaderinc:387-404 — each look evaluates the stone 7 times (about 14 to 28 texture reads, 90 to 150 hashes). The four shadow taps are multiplied to 0 past `pixel = 0.7 * scale` (0.19 on street flags, 0.14 on setts), yet the look runs to 1.8 * scale: the whole middle distance of a town pays them for nothing.
Fix: `taps = pixel < scale * 0.7 ? 6 : 2` (the two gradient taps still colour `facing`). Identical picture.
Prove: render_probe in Bree at zoom 60 to 150.

### F18 · Stones read the noise texture at its finest level however far away · cost · medium · CONFIRMED
TB:16 and S/land_way.gdshaderinc:8 — textureLod(..., 0.0) on a 256-texel picture at xz / 0.35 to xz / 1.3. At pixel 0.05 neighbours on screen are about 36 texels apart at xz / 0.35: neighbouring pixels share no texels and get unrelated values, so it is dear on the texture cache and shimmers too.
Fix: an explicit level from pixel, scale and 256 passed in (still no derivatives, legal in any branch).
Prove: render_probe in Bree; half-pixel difference image.

### F19 · Floors that never cut into the land still carry discard · cost · medium · CONFIRMED (engine source read)
TB:1568, 2135. `discard` in the code marks the shader uses_discard, and Godot 4.7.2 then refuses it the shared depth material (scene_shader_forward_clustered.h:300). On Forward+ the depth pre-pass runs this fragment, which must work out the road field and its fbm to know the second discard. Indoor rooms, inner streets and caves have `land_sides` 0 and can never discard. Floors cast no shadow, so shadow passes are not affected; Mobile has no opaque pre-pass, there it costs only early depth writes.
Fix: a LAND_CUT define, set when `land_sides != 0`; without it no discard is compiled.
Prove: Godot's GPU timestamps for the depth pre-pass in a town.

### F20 · Footprint ground and barrows use the full water shader · cost · medium · CONFIRMED
src/runtime/world/local_space_root.gd:1173 and src/runtime/rooms/portal_icon.gd:966 set MapTerrain.GROUND_SHADER (terrain.gdshader) whatever the terrain type, land (0 to 3) included. TB:4 measures that shader at 40,348 instructions and 223 spills against 22,207 and 3. They also miss terrain_land's ground pictures, so the ground round a house differs from the yard beside it.
Fix: choose through RoomAttach.ground_material() by type, the one owner; add the kind to the warm set.
Prove: count of FootprintGround nodes by terrain_type; render_probe.

### F21 · What the uniforms alone decide is looped for every pixel or vertex · cost · low · CONFIRMED
TB:1123-1159 loops 8 cells or up to 15 rectangles a pixel even when no neighbour differs; TB:2094-2096 loops for `partners`; TB:1392-1418 turns up to 25 colours to sRGB (3 pow each) at every vertex of the relief mesh.
Fix: RoomFloor.lay() has all inputs: set `same_grounds`, `any_other_ground` and `road_partners` as uniforms. Prove: render_probe.

### F22 · Water worked out and then multiplied by 0 · cost · medium · CONFIRMED
TB:1999-2045 — every pixel of a river room runs two flowing() (6 noise_d each) and streaks() (10 noises), also where `open` is 0 (dry bank) and where `sea` is 1 (open sea takes `swell`, `chop`, `lines`, foam out again at 2030, 2036, 2061).
Fix: `open` and `sea` first; the block only where `open > 0.0`, the river's part only where `sea < 1.0`. Prove: render_probe over open sea.

### F23 · Proposal for FIX.575: four plain variants beside today's two · cost · high · PLAUSIBLE
Dearest sections by reading, for a pixel that uses them: (1) stones with parallax: 16 + 7 stones; (2) stones without: 7 stones, 25 to 30 reads; (3) rock: 55 noises; (4) land_blend near a border: warp 6 noises, then a whole second ground (rock or stones again), loops of 4 cells or 16 rectangles; (5) track(): 5 fbm and about 14 noises; (6) road_line_field(): up to 7 noises a line, 2 lines or 4 arms; (7) the 9 wasted noises of F14, on every pixel.
A uniform bool keeps all code compiled (performance.md), so in this order:
1. No new variant: F13, F14, F17, F12, F16. Measure.
2. Variants of LAND_FLOOR where the CPU knows a feature is absent, today's shader staying as the full one: PLAIN_GROUND (types 0 and 1, no road, no other ground, no cut), PLAIN_ROCK (type 2 or floor_kind 7, the same absences), PLAIN_STREET (stone floors, no cut, no blend), INNER (planks, earth, rushes, sand and peoples' floors; no cut, blend, road or frontage). At most 4 more shaders, each in the 2 mesh formats of RoomAttach.warm_drawn().
Two conditions: the choice must be made after RoomMaterials.dress(), which changes terrain_type, floor_kind and culture_floor on a finished material; and the new kinds must enter warm_drawn() (PERF.155), or they freeze in play.
Prove: FIX.575's four views; the tour's pipeline count.

### F24 · Declared and set, never read · cost · low · CONFIRMED
TB:84 `flow_direction` (set by RoomFloor.set_water()) is read nowhere in this shader. In no shader at all: S/edge_wander cliff_reach(), cut_reach(), toe_reach(), CLIFF_CLOSE; S/cover_ground cover_is_grass(); S/cover_codecs cover_kind(), cover_accent(); S/ground_surface GS_STONES; S/ground_pictures GS_GRASS_WILD, GS_GRAVEL, GS_HEATH. No run-time cost. Delete them (the codecs from their generator).

## Design

### F25 · The line between two grounds is decided twice, by different noises · design · medium · CONFIRMED
Floors bend it with ground_warp() (TB:689, whole-number hash, up to 5.8 units, softness 0.3 + 1.5 pixel); the land bends the same border with `bend` (S/world_terrain_body.gdshaderinc, the rooms_drawn block: noise texture, softness 0.08 of a cell = 1.28 units). Where the window's floors give way to the baked land the border moves and its width changes.
Fix: one function of the map position in a shared include, read by both (as edge_wander is for the cut). It changes the land's bake. Prove: the same place drawn as floor and as land, overlaid.

### F26 · A town's street is not the same stone on floor and land · design · low · CONFIRMED
S/road_stones.gdshaderinc:41-56 states one colour and mottle for both. street_stones() (TB:351-357) then adds a warm/cool tint (up to 5 %), fbm (6 %), joint moss and damp patches (12 %) that S/road_surface.gdshaderinc:135-136 lacks.
Fix: move those terms into one street_colour(xz, look, pixel) in road_stones, called by both. Prove: picture across a town's edge.

### F27 · Five copies of one value noise, three in the dearer form · design · low · CONFIRMED
noise(), road_noise() (TB:238, 243), cover_noise_at() (S/ground_cover), edge_noise() (S/edge_wander:5), road_line_noise() (S/road_line:14). The last two and noise_d() call cell_hash() four times where lattice_hash() shares the multiplications. Same values either way.
Fix: one value_noise() in hash_noise.gdshaderinc. Prove: bit-equal by definition; compile smoke.

## Visual

### F28 · "Polished" halls, marble and boards are as matt as earth · visual · medium · CONFIRMED
Gloss comes only from `crowns = smoothstep(0.62, 0.94, stone_height)` (TB:2255) and `weights.z`. dwarven_grand() returns height 0.64 (TB:460), crowns about 0.01, and floor_material_weights() returns 0 for any people's floor (TB:1460): roughness stays 0.95. Peoples' pictures and planks keep height 0.6: exactly 0.95. Tiles and marble get at most 0.67, never the polish. The slabs also have no edge relief: dwarven_tiles() returns only a tilt although its height falls at the bevel, and planks() returns none.
Proposal: a gloss per floor look (grand hall about 0.45, marble 0.35, boards 0.7, elven paving 0.6), less in joints and scuffs, and a slope from the distance to the edge already worked out. Few operations, a large gain under torches. Prove: pictures of a grand hall, a marble room, an inn.

### F29 · Stones jump at 14 and 30 units from the camera · visual · medium · CONFIRMED logic, PLAUSIBLE how visible
S/road_stones.gdshaderinc:478-483 — 16 steps, then 8, then none, with no fade. At 30 units a stone's top shifts by up to depth * tan(view) (0.07 at 45 degrees on setts, 0.36 at the lowest angle), a ring that moves with the player. S/rock_parallax.gdshaderinc:12 fades the same thing.
Fix: scale depth by `1.0 - smoothstep(20.0, 30.0, away)` as the rock does. Prove: a slow forward walk on a street.

### F30 · Joints of dwarven floors widen with distance and never fade · visual · low · CONFIRMED (computed)
TB:415, 448, 451 widen the joint by 0.7 pixel without lowering its strength, though the comment says far off it is a plain mottle. Mean joint cover worked out numerically: tiles 5 % near, 23 % at pixel 0.4, 39 % at 0.8; grand 5 %, 35 %, 58 %. The floor's mean darkens about 9 % (tiles, pixel 0.4) and the pale inlay grows from 2 % to 10 %.
Fix: multiply by true width / drawn width, the usual constant-cover line. Prove: the numbers above, flat.

### F31 · Snow, frost and puddle edges are not filtered · visual · low · CONFIRMED
S/ground_cover.gdshaderinc:156-181 has no pixel size: frost at p * 5.0 through a smoothstep, snow edge 0.16 wide, puddles at p * 3.1 with roughness 0.04 inside (TB:2287). In an orbit view these are under a pixel and glitter.
Fix: pass `pixel`, fade the 3.1 and 5.0 terms to their mean and widen the thresholds by it; raise the puddle's roughness with distance. Prove: half-pixel difference image of a rainy field at zoom 150.

## Checked and fine
- Varyings: 7 of the shader's own, about 15 components. Uniform arrays: ground_rects and rect_grounds [16] are the largest in the floor; loops have constant or min(rect_count, 16) bounds.
- hash_noise: whole-number hashes, 24 kept bits, exact in a float; the same on every GPU. `same_grounds` uses 25 bits of an int.
- road_line: atan has a held second argument, square roots of 1 + x*x, no zero-width smoothstep; `bend` is at least half the extent.
- road_stones: smoothstep(1 - wear.x, 1 - 0.4 * wear.x) would be undefined at wear.x = 0, but no caller passes less than 0.04. cos, sin and sqrt are inside their domain; every RoadStone field is set on every path.
- normalize(pool.yz): water.py pool_shape() always gives a unit way for kind 2. bank_along()'s division: only where before and after have one sign.
- floor_picture()'s division by `picture.rgb`: every sample is set together with floor_grain_on (RoomAttach.bind_floor_maps()); a missing one has amount 0. frame_soil sets its own.
- gs_hex weights are never negative; pow(lost, ...) is held to 0.25 or more; cover_kind reads bytes with rounding.
- field_layer(): whole-number division right for negatives; ring from a rounded square root.
- ROUGHNESS is at least 0.04. Colour-space hints fit: ground colours are source_color and turned back by srgb_in(); the culture picture is read raw on purpose.
- sea_noise has no repeat hint but the engine's default for spatial shaders is repeat, and callers use fract().
- TIME: flows use fract(TIME / cycle); one small jump at Godot's hourly rollover.
- tuft_sink, shell_cells, loose_stones, frame_soil (its body is palette_opaque, the coordinator's): no finding. All uniforms of the files read are set somewhere, except by design (defaults).
- GLSL level: uint, texelFetch, textureGrad, arrays of constants: all in GLSL ES 3.0 / GL 3.3. Picture arrays are left out on Compatibility.
