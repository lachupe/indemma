---
id: "FEAT.382"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.382 — Foliage and ground light from the Terrain3D study: round crowns, light through leaves and grass, ground roughness and a wet sheen
Area: runtime shaders: src/runtime/world/shaders/palette_canopy.gdshader, palette_cutout.gdshader, palette.gdshaderinc,
cover_clutter.gdshader, ground_surface.gdshaderinc, world_terrain.gdshader, world_surface.gdshaderinc; assets/ground/pack_ground.py;
src/runtime/world/land_bake.gd
Depends on: none (part B is easier after the sky-look work, feat/375-sky, has landed: it decides the sky's colour)
Owner: unassigned

## Goal and scope

Terrain3D's demo pictures look real mostly through lighting and foliage shading, not through its terrain code
([study](../../../reviews/terrain3d-study-2026-11-27.md); its `doc/docs/environment.md`, "Foliage Material"). Take the
parts that fit our muted Tolkien look ([decisions](../../../decisions/current-project-decisions.md), "Readability"):
softer, rounder woods and grass that glow a little against the sun, and ground that looks wet when it is wet. Nothing
may get glossy, bright or "plastic"; the map stays readable. Three parts, landable apart (A first; C last, after the other lighting work):

### A. Foliage (small: shaders only)

1. **Round crowns.** Tree crowns and bushes light as one rounded mass, not as a speckle of separate cards. Terrain3D's
   trick: the canopy's vertex normals point out from the model's centre:
   ```glsl
   void vertex() {
   	NORMAL = normalize(VERTEX);   // VERTEX in model space: out from the model's origin
   	TANGENT = normalize(cross(NORMAL, vec3(0.0, 0.0, 1.0)));
   	BINORMAL = normalize(cross(NORMAL, TANGENT));
   }
   ```
   Refinements to judge on the pictures: take the centre at the crown's middle, not the model's foot (origin + a
   height, e.g. a uniform from the mesh AABB, or `VERTEX - crown_centre`); mix rather than replace
   (`NORMAL = normalize(mix(NORMAL, normalize(VERTEX - crown_centre), roundness))`, roundness ~0.6-0.8) so the leaf
   cards keep some grain. Where: `palette_canopy.gdshader` (dark woods' crowns, `Palette.canopy()`), the leaf
   surfaces that go through `Palette.foliage()` (`src/runtime/ground/palette.gd:292, 311`), and the crowns of
   `wood_crowns.gd` / `room_trees.gd`. Only leaf surfaces, never bark: the trunk keeps its own normals (the models
   name their leaf surface; `wood_crowns.gd:123-126` already finds it).
2. **Light through leaves and grass.** Thin leaves and blades glow when the sun is behind them. Godot's built-in:
   ```glsl
   uniform vec3 backlight : source_color = vec3(0.35, 0.38, 0.25);   // muted, greenish; tune on pictures
   void fragment() { BACKLIGHT = backlight; }
   ```
   Where: `palette_cutout.gdshader` (leaf cards, already `cull_disabled`), the leaf surfaces of `palette_canopy`,
   `cover_clutter.gdshader` (grass, crops, tufts). `BACKLIGHT` needs a lit shader (not `unshaded`) and works with
   `diffuse_burley` (ours). Check its cost on the Compatibility renderer.
3. **Both faces lit** (`if (!FRONT_FACING) NORMAL = -NORMAL;`): already in `palette_cutout.gdshader:14-15`; add to any
   other two-sided leaf shader that lacks it.
4. Grass (`cover_clutter.gdshader:29`) already bends its normals 60% towards up; keep that, add only the backlight.

The sight rules in these shaders (canopy opening, `SightClear`, `sight_cleared()`) must stay exactly as they are.

### B. Ground roughness and a wet sheen (medium: pack, land shader, bake)

Today the land is `unshaded` and lights itself (`world_terrain.gdshader`, end of `fragment()`): a relief-map light from
the north-west (`slope_light.gdshaderinc`, `SLOPE_LIGHT_FROM`) mixed with the rooms' light (`lit_as_rooms()`,
`world_surface.gdshaderinc:78`). It is diffuse only: no highlight, so wet and dry ground, rock and mud differ only
in colour. The ground pack (`assets/ground/pack_ground.py`) keeps colour + height and NormalGL x, y + AO; the
roughness pictures of the ambientCG sets are dropped, and `ground_normals.webp`'s alpha is a constant 255.

Proposal (keep the land's own lighting; do NOT switch the land to Godot's lit shader: the relief light is what the
mountains are read by):

1. **Pack roughness into the free alpha** of `ground_normals.webp`: each ambientCG set has `*_Roughness.jpg` in the
   downloads (`../assets/downloads/ambientcg-*`, listed in `assets/ground/README.md`); sets without one (ElvenPaving,
   Planks029L's own pictures, the spare) get a constant per layer. Mean roughness per layer printed like
   `LAYER_MEAN`. Same reads as today: the normal texel is already fetched, so roughness costs no extra tap.
2. **Blend it** like the normals in `ground_surface.gdshaderinc` (the hex taps and the height mix that already weigh
   `g0.a/g1.a/g2.a`), giving one roughness per pixel.
3. **Wetness lowers it.** We already know where ground is wet: weather wetness (global uniforms shared with room
   floors), marsh (`marsh_wet()`), `room_wet`, road pools (`road_pool`, `road_pool_sheen()`), the bank under a cut.
   Terrain3D's rule: `rough = clamp(rough - wet, 0, 1)`; for us `rough = mix(rough, 0.15, wet)`.
4. **One small highlight** in the land's own light, after `lit_as_rooms()`: a sun highlight (Blinn-Phong or GGX on
   `lit_normal`, the half-vector of the sun direction the rooms are lit by and the view), scaled by
   `(1 - rough)^2` and kept faint (a cap like 0.15 of the sun's colour), plus the sky's colour by Fresnel only where
   wet (the road pools already do this: reuse `road_pool_sheen()`'s idea). Dry grass and earth (rough ~0.9) must
   look as today.
5. **Baked ring 0.** The highlight depends on the view, so it stays live; the bake must carry roughness. `land_bake.gd`
   has 3 passes of RGB (`bake_pass` 0 colour, 1 normal x/z + flat water, 2 snow hold/road/water) and no free channel:
   choose between a 4th pass (cost: one more chunk pass, ~1/3 more bake texture memory) or the alpha of pass 1
   (if the bake textures keep alpha). A design call; a Fable adviser may decide.
6. Rocks (`mountain_surface.gdshaderinc`, Rock030/Gravel040/Snow006) the same way; snow and ice get a low roughness
   for a faint glint at low sun.

What B gives, honestly: wet roads, marsh, banks and rock after rain glint faintly at a low sun; mud reads different
from dry earth; snow and ice sparkle a little. Dry land looks the same. It is a modest gain, mostly in weather and at
dawn or dusk. The bigger reason Terrain3D's pictures look photographic is the sky lighting everything (an HDRI or sky
shader feeding Godot's PBR light); our land does not take the sky's light by design (readability), and that is the
sky-look work's question, not this ticket's.

### C. Natural land light: the land lit by the sky and the sun (large; formerly FEAT.383)

**First step, before any code: check it against the other lighting work** -- FEAT.375 (the new sky, feat/375-sky),
FEAT.373 (bounce light: SSAO/SSIL/SDFGI as a Graphics row, feat/373-bounce-light) and any later lighting ticket.
Read their records and hand-over notes, list what each already sets in `MapLighting` and the Environment (ambient
source, sky contribution, shadow distances, Graphics rows), and settle with them (or a Fable adviser) one owner for
each setting, so part C adds one Graphics row and does not fight their settings. Implement after they have landed.

The user, 2026-11-27, after the Terrain3D study ("most of the photographic look comes from the sky lighting
everything, and we keep that off the land"): "Lets turn it on!" -- "For some modes?"

Today the land is `render_mode unshaded, cull_back, shadows_disabled` (`world_terrain.gdshader:12`) and lights itself:
a fixed relief shade from the north-west (`slope_light()`, `SLOPE_LIGHT_FROM`) times the rooms' sun and ambient
copied in by hand (`lit_as_rooms()`, `world_surface.gdshaderinc:78`, uniforms from `MapLighting.flat_light()` via
`map_horizon.gd` `apply_light()`). Consequences:

- no shadow falls on the land: not of trees, houses, walls, figures, nor of the land itself;
- no light from the sky (FEAT.375's new sky shapes only what is seen of the sky);
- FEAT.373's SSAO, SSIL and SDFGI never touch the land (unshaded pixels take no ambient), only rooms and models;
- no highlight or roughness response (FEAT.382 B);
- at dawn and dusk the fixed north-west shade disagrees with the real sun's direction.

Add a **Graphics row, Land light: Map (today, exactly) / Natural**, like FEAT.373's Bounce light row. Natural:

1. **A lit variant of the land shader** (`#define LAND_LIT`, not `unshaded`): the fragment writes ALBEDO (the ground's
   colour as authored, linear), NORMAL (the drawn normal with the bump, capped lean as `slope_sun_normal()` today if
   the pictures want it), ROUGHNESS (FEAT.382 B, or a constant ~0.9 until then), AO from the ground pack, and Godot
   does sun, shadows, ambient, fog, SSAO/SSIL/SDFGI. Drop `lit_as_rooms()` and `sky_tint` in this variant: the land
   and the rooms then light by one path, which also removes the Compatibility two-pass mismatch that `lit_split`
   works round.
2. **Shadows on the land**: `shadows_disabled` off in LAND_LIT; the directional shadow's reach and split distances
   checked for the land (tree and house shadows near the character; MapLighting's `shadow_for_height()` already eases
   low-sun shadows). The land itself casting (hills shading valleys) only if the shadow distance allows; otherwise not.
3. **Sky ambient**: in Natural the environment's ambient comes from the sky (FEAT.375's sky, `ambient_light_source`
   SKY with a sky contribution below 1, tinted by MapLighting's hour and Darkness as today), so the land, rooms and
   models take the sky's colour by the hour. Check that rooms and caves are not lit by the open sky (MapLighting's
   cave and rock layers).
4. **The relief shade fades with the zoom**: full at the map/overview zoom (the mountains are read by it), gone at play
   zoom, where the real sun shapes the slopes. One uniform from the camera's zoom; the curve chosen on pictures.
5. **The baked ring 0 (LandBake)**: today pass 0 bakes the finished colour. In Natural it must bake the unlit albedo
   (and keep normal x/z, water in pass 1), so the live light is not applied twice. Coarser rings run LAND_LIT live
   (PERF.38's light variant can be lit too).
6. **The distant map's tiles and horizon** (`map_horizon.gd`, `world_surface.gdshaderinc`) use `lit_as_rooms()` too;
   they stay unshaded at first and take the land's average light so the seam to the land does not jump; follow-up if
   the pictures show a seam.

Map stays the default until the user has seen the pictures; then the user decides a default per preset.

C's own acceptance:

- Map: pixel-identical to today (capture diff).
- Natural: tree, house and figure shadows on the land; sky colour in the ground's shading by the hour; FEAT.373's
  Shading/Full visibly reach the land; no step in brightness at a room's edge (land against a room's ground, same
  colour) in Forward+, Mobile and Compatibility.
- Readability rule (decisions, "Readability, discovery and figures"): nothing darker than today's land at play zoom
  by more than a set margin, valleys and the character never in near-black; the overview zoom reads the mountains as
  well as Map does.
- Frame cost on the ThinkPad at the tour's views stated for Map and Natural; Natural may cost more, it is a choice.

C's validation: Off-screen captures on arch (Light jobs): open land, a wood edge, a mountain pass, Bree's street, a cave mouth, the
same view at 08:00, 12:00, 19:00, in cloud and at night; Map vs Natural, each with Bounce light Off/Shading/Full.
`graphics_settings_smoke` for the row; PERF.1 tour numbers; quick gate. The bake change (5) needs `preview_bake.sh`
of the land bake only if baked files change (they should not: LandBake runs in the client).

C's evidence:

- [Terrain3D study](../../../reviews/terrain3d-study-2026-11-27.md): its look comes first from lighting (white sun,
  sky light, PBR) per its `doc/docs/environment.md`; we already share two of its ground texture sets.
- The relief shade's history: `slope_light.gdshaderinc` header (review 2026-09-30, T6); the 40 degree sun lean chosen
  by the user on 2026-10-01 (`SLOPE_SUN_LEAN`, `tests/terrain_smoke.gd`).
- Related: FEAT.375 (sky look), FEAT.373 (bounce light: does not reach the land without this), FEAT.382 (roughness,
  foliage light), PERF.38 (light far-ring variant), FEAT.198 (bake the outer rings).
- Design calls that would stop a worker (sky contribution strength, relief fade curve, shadow distance) go to a Fable
  adviser; the user judges the pictures.

## Acceptance

- A: crowns read as rounded masses with a lit and a shaded side; leaves and grass glow faintly against the sun; bark,
  props and the sight rules unchanged; no colour brighter or more saturated than today's palette.
- B: dry ground identical to today (pictures side by side); wet ground, pools, marsh and rock show a faint highlight
  only at the angles where it should; no sparkle noise at distance (roughness mip-filtered, the highlight faded by
  distance like the near detail).
- Frame cost within noise for A; for B at most ~0.5 ms GPU on the ThinkPad at the tour's views.
- Works on Forward+, Mobile and Compatibility; the shaders still warm in the start's warm-up.

## Validation

Off-screen captures on arch (Light jobs, never while a package runs): a wood edge, a lone tree, a meadow and a road,
each with the sun behind and in front, by day and at dusk; for B also in rain and in snow. PERF.1 tour numbers before
and after. Quick gate. B needs `preview_bake.sh` (the pack and the land bake change), then one landing bake.

## Decisions and evidence

- The user, 2026-11-28, playing with all FEAT.373 Lighting rows on: "I do not see the shadows". Expected today: the land is unshaded, so neither the sun nor the Lighting rows put shadows on it; part C is what brings them.
- The user, 2026-11-27: natural land light goes here as part C, "to at least check with the other plugins and later implementation".
- The user, 2026-11-27, after the Terrain3D study: "file this together as a ticket, with enough details and material
  to pick it up easy". The user asked whether the missing roughness can be improved and what it would give (answered
  in B above).
- Terrain3D's own advice (environment.md): lighting first, then textures with heights, foliage assets, a foliage
  shader, environment polish. Its wetness rule is in its `src/shaders/main.glsl` (colour map alpha: `wet = 1 - 2a;
  roughness = clamp(rough - wet, 0, 1); specular += wet`); MIT, keep the notice if its lines are copied.
- We already use two of its demo's three texture sets (ambientCG Ground037, Rock030; data/asset-provenance.json).
- Muted look and readability over atmosphere: decisions, "Readability, discovery and figures".

- B's bake channel, decided by the worker 2026-11-28 (the ticket left it to the worker or a Fable adviser): neither a 4th
  pass nor a free channel, and no roughness in the ground pack. The roughness comes from what the live tail already knows:
  water and road pools (pass 1 b, pass 2), the cover's wet, puddles, frost, lying snow and ice (GroundCover, live), the marsh
  (one read of the classes in the sampled tail; marsh_share in the full shader), snow above the snow line (height and brightness).
  Reasons: a 4th pass draws the whole land shader once more per baked chunk (about a third more bake GPU on the ThinkPad, far over
  B's 0.5 ms); the passes have no clean free channel (pass 1 b is the flat water the road pools are read from, pass 2 r the
  snow's hold); and per-texel roughness from the pictures would not show: dry ground (0.95) takes no highlight by the acceptance's
  own rule, and wetness pulls every ground to 0.45 / 0.05 whatever its picture said. Reopen with a pack alpha only if pictures
  of damp gravel or rock ask for it. Roughness and specular are the room floors' own (terrain_body.gdshaderinc), so a wet room and
  the wet land beside it now shine alike (before, the room had Godot's highlight and the land none).

- C's settings, one owner each (checked 2026-11-28 against what landed of FEAT.373, FEAT.375, FEAT.378; the user, 2026-11-28,
  through the Godot-settings session: no shadows and no SSAO on the open land with every Lighting row on: "Hand to FEAT.382"):
  - ambient colour and energy: MapLighting (SkyModel by hour, cloud, snow, Darkness; roof, rock and cave skies), as before;
  - ambient source and sky contribution: MapLighting.apply_land_light(), the one place after SkyDome.attach()'s COLOR: Map COLOR
    (as always), Natural BG with ambient_light_sky_contribution NATURAL_SKY_SHARE 0.25 times how open the sky is (`_under`:
    none under a roof or rock). 0.5 cast the land cold blue-grey on the pictures;
  - the sky material: FEAT.375 / FEAT.378 (SkyDome); C only lets the ambient read it, it sets nothing of the sky;
  - sun energy, colour, direction, shadow reach (shadow_reach()) and low-sun bias/opacity (shadow_for_height()): MapLighting;
    on/off: the Shadows row. C changes none of them: the land now receives what the sun already cast;
  - SSAO, SSIL, SDFGI, Flat fill: FEAT.373's Lighting rows (GraphicsSettings.apply_lighting()); they reach the land in Natural;
  - the land's shader variant and its relief shade: the Land light row (GraphicsSettings LAND_LIGHT_*, WorldTerrain.set_land_lit(),
    LandBake.set_lit()); relief_share = 1 - MapLighting.closeness() (none at play zoom, all once the map is read);
  - the distant map's tiles and horizon: unchanged (unshaded, flat_light()); a seam in Natural is a follow-up if pictures show one.
  The bake (item 5) needs no change: pass 0 is already the colour before any light (the light is in the live tail).

## Handoff / resume

Updated: 2026-11-28
C (feat/382-c-land-light): Graphics > Land light, Map (default, every preset, Compatibility always) / Natural (Forward+, Mobile).
world_terrain.gdshader LAND_LIT: render_mode lit (diffuse_burley, shadows received), ALBEDO the colour before light, NORMAL the
bumped normal, ROUGHNESS/SPECULAR part B's, relief shade times relief_share; Map's code path untouched. LandBake.variant(define, lit),
set_lit(); WorldTerrain.set_land_lit() swaps the rings (ring 0 through the bake); flat_light() carries "natural" and "relief";
the lit variants warm at the start when Natural is stored, else compile on the first switch. graphics_settings_smoke checks the row
and the ambient source; sky_capture.gd and frame_cost_probe.gd take --land-light.
C validation (2026-11-28, arch, RTX 3060 Ti, Forward+): off-screen captures, room 2699, noon and 17:48, room/low/survey and first
person, dry and wet, Map vs Natural with the Lighting rows off (sky_capture.gd --lighting-off) and on (arch's own file: SSAO, SSIL,
SDFGI 1.2). Natural with the rows off: tree and figure shadows on the open land, Map's warm hue (blue minus red within 1-6 of
Map), brightness within +-6 of Map (room view at a low sun 70 against 73: the shadows), survey zoom read by the relief shade as
in Map. With SDFGI on the land takes its sky light's blue (as stone does: the dialog's "World light from sky", FEAT.373): the user's
call whether that row stays on. Map against main: the land identical (low sun and survey 0.05-0.08 mean; the rest grass sway and
a wet shot's carry-over in the capture order). Frame cost (frame_cost_probe.gd, 1080p, GPU ms, room 2699, rows off): main 25.85
(two runs 25.8-25.9), C Map 25.2-26.2, C Natural 26.2-26.3: about +0.4 ms, within the run-to-run spread. Not measured: the
ThinkPad, Mobile; Compatibility draws Map only. quick_gate PASSED on 8627a4b40 (4 of 4).
Follow-ups (not done): the distant map's tiles stay unshaded in Natural (a seam only if pictures show one); the lit full-shader
variant is warmed at the start only for ring 0, the outer rings compile on the first switch.
Commit: all three parts landed 2026-11-28: A (feat/382-a-foliage@2bf4870ee), B (f29f45e1d), C (2919b388e)
Implemented: B. world_surface.gdshaderinc land_sheen() (GGX, Schlick, Smith as Godot lights a floor; f0 = 0.16 spec^2; none
above roughness 0.9, whole from 0.75; capped at LAND_SHEEN_MOST 0.06 of the sun: 0.15 drew a pale streak across soaked ground
into a low sun) and lit_as_rooms_sheen() (the highlight in the sun's pass, Compatibility's split kept). world_terrain.gdshader's
live tail works land_rough / land_spec from the room floors' values (dry 0.95/0.18, marsh 0.62, high snow 0.55, wet 0.45,
puddle 0.05/0.6, frost, lying snow 0.85, ice 0.15, road pools 0.08/0.55), fades the highlight with the pixel's size (none at the
map's zoom, no glitter) and adds a faint sky (LAND_WET_SKY 0.12) by Fresnel on soaked ground and ice. Nothing in the bake or the
ground pack changes (see the decision above). Rocks: dry rock takes no highlight; wet rock follows the cover's wet; snow fields
above the snow line glint a little at low sun.
Validation: off-screen captures, room 2699, main vs B: dry shots differ by at most 0.26 mean (other commits on main); wet noon,
wet 17:48, soaked ground into the low sun (tools/sky_capture.gd light-wet-*). quick_gate PASSED on 1cbf79bfb (3 of 3, python 54) before the merge of main with A; again after it, below.
A (landed): round crowns: `Palette.crowned(material, mesh, surface)` gives a leaf surface's canopy/foliage twin a `crown`
uniform (the middle of that surface's bounds, roundness `Palette.CROWN_ROUNDNESS` 0.55: 0.7 lost the leaves' grain on the
pictures) and palette.gdshaderinc `crown_vertex()` (under `PALETTE_CROWN`, palette_canopy only) leans the normals out from it
before the distance dial. Wood keeps its normals: a surface whose material is named wood/bark/trunk/log/stem/branch/_defaultMat
(`Palette.NOT_LEAVES`; the Nature Kit's woodBark, woodBarkDark, woodBirch) is left as it is; a mesh of one surface (a kit tree,
trunk and leaves in one) fades the lean out over its lowest quarter (`crown_floor`). Wired where tree meshes are made:
TerrainDressing.canopy_mesh, SideDraw.leaves/tree_mesh and its side crown, MapFiller.mesh_for, DressingLook (kit trees),
RoomTrees' clumps. BACKLIGHT (muted green, 0.30/0.32/0.20; grass 0.26/0.28/0.16) on canopy leaf surfaces, cut-out leaf cards
and CoverClutter. Both faces: Godot already flips a back face's normal under cull_disabled (DO_SIDE_CHECK), so the grass needs
no line; palette_cutout's own flip is kept as it was. Sight rules untouched.
Validation: quick_gate PASSED on 97f9df415 (4 of 4, python 70); tests/foliage_clear_rules_smoke.gd (round_crowns(): wood kept, leaves leaned, sight rule kept, shared); off-screen
captures, room 2699 (wood edge by the road), main vs A, noon and 17:48, room/low/survey views, first person into the low sun and
with it behind (tools/sky_capture.gd `light-*` shots). Not measured: PERF.1 tour (the GPU was shared with the perf switches run).
Next action: the shots check (verify_tickets.py) of A, B and C; the user judges the pictures, sets a Land light default per preset, and
chooses whether SDFGI's "World light from sky" stays on with Natural (its blue cast on the land).
Blockers / unverified: PERF.1 tour and the ThinkPad's frame cost not run; Mobile not captured (Compatibility draws Map only).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: A, B and C landed 2026-11-28; next: tools/verify_tickets.py capture --stage=shots, verdicts, apply; the user chooses whether SDFGI's sky light stays on with Natural
- the branch field was: main@2919b388e

## Refresh 2026-12-22

On main since 2026-11-28: 2919b388e (old history, came over with the import aed458f614 of 2026-12-01). All three parts are on main. The choice of a default per preset is still open above. Open: an independent review and the named check (tests/graphics_settings_smoke.gd).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
