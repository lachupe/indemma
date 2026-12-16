# Land rendering: what runs where, and what can leave runtime

Source studied: main `151fe3ff5b`, not the still-changing PERF.38 branch. This is a feasibility study, not an accepted
implementation or a benchmark of a replacement. PERF.15/33 own ground appearance; PERF.38 owns far-ring simplification.
See [the rendering proof](rendering-proof-2026-12-07.md), section 10, for the current recipe census and memory assumptions.
The named world/land/floor source files are unchanged on main `08f000c999`, fetched during this study. Its newer PERF.15
refinement and FIX.996 evidence were read separately; their plans and reported measurements are not new probe results here.

The user's request: study the current land shader and its embedding; draw how things flow; simplify by precalculating,
dropping less useful work, and possibly applying smaller shaders over each other. Offline means preparation before runtime.

## The current embedding

```mermaid
flowchart TD
  D["Offline map data: heights, classes, cover, roads"] --> U["CPU: WorldTerrain, GroundTextures, LandPaint"]
  U --> V["Eight terrain rings: vertex shader places heights and joins ring edges"]
  U --> B["Runtime LandBake: full appearance graph, three offscreen output passes"]
  B --> C["Camera cache: three spatial levels of colour, bump, cover and validity"]
  V --> N["Near ring: sample the cache when available"]
  C --> N
  V --> F["Outer rings: evaluate full appearance per screen pixel"]
  U --> F
  N --> T["Live weather, optional fine detail and steep faces, lighting and visibility tint"]
  F --> T
  T --> P["Rendered world"]
  R["Separate room meshes: terrain_land / terrain_body procedural floors and corner blending"] --> P
```

`WorldTerrain.build_rings():513` makes eight meshes/materials, initially all using `world_terrain.gdshader`.
`LandBake.frame():142` can replace ring 0's material with LAND_SAMPLED. It makes three 256-square SubViewports using
LAND_BAKE, drawing chunks into three spatial levels (64, 192, 512 units across). Each level keeps colour, bump/water,
cover metadata and validity: twelve explicit cache texture uniforms in the sampled shader. This is a runtime cache,
not a shipped offline appearance library. Compatibility has no RenderingDevice and does not use this runtime cache.
With land detail off, or before the cache shaders are ready, ring 0 uses the live program. Once sampled drawing starts,
missing chunks use a cheap class-colour stand-in, not the full graph. The original source includes many functions;
preprocessor definitions and call reachability determine what each compiled variant actually retains.

The room-floor renderer is separate: `terrain_land.gdshader` includes `terrain_body.gdshaderinc` with LAND_FLOOR.
Its procedural ground, roads, floors and neighbours are not calls to the continuous world's ground shader. The shared
`ground_cover` include supplies weather appearance to both. World masks prevent the continuous land from incorrectly
drawing over built floors/footprints; those ownership semantics are essential even after material work is simplified.
`water_reaches.gd` and the water shaders are further renderers; the land also retains coarse water/shore appearance.

## Inside the current world shader

| Stage | What it does | Source anchor |
|---|---|---|
| Vertex placement | Reads world/near heights, snaps the near mesh to cuts, eases ring edges to the next grid, computes slope, drops skirts and footprint areas | `world_terrain.gdshader:1346` |
| Pixel ownership | Discards inner ring overlap, built-floor footprints, land cuts, sight cutaway and map edges | `world_terrain.gdshader:1425` |
| Cover selection | Warps coordinates, reads neighbouring cell records, weights regional/room patches, merges and ranks up to 16 candidate kinds, decodes state and accents | `cover_ground.gdshaderinc:403` |
| Lowland appearance | Fine/broad hex-tiling samples of ground layers, height blending, normal blending, state tint and accent noise; also grass, worn earth, marsh and litter | `ground_surface.gdshaderinc:225`, `:253`, `:276` |
| Mountains | Rock/scree/strata, face material, bump and slope/height-dependent snow | `mountain_surface.gdshaderinc`; world fragment `:1613` onward |
| Room contribution | Blend room grounds into the continuous surface, respecting room ownership, corners, water and steep-face limits | world fragment `:1713` onward |
| Ways and shores | Paint routes, blend road materials, stones, pools, kerbs and shore effects; combine their normals and metadata | `land_paint.gdshaderinc:201`; world fragment `:1841` onward |
| Cache output | LAND_BAKE outputs colour, bump/water and cover metadata; skips the live tail | world fragment `:1943` |
| Sampled input | LAND_SAMPLED reads the three cache levels instead of the full main material graph; steep faces can remain live | world fragment `:1501` |
| Dynamic tail | Current snow/frost/ice/wetness, optional map/zone/grid markings, grain and near detail, sheen and lighting | world fragment `:1960` onward |

These are dependencies and broad source order, not a claim that every branch runs at every pixel. For example, fine
ground can be off, distant texture scales fade out, and Compatibility excludes the textured ground/mountain paths.
`land_near_detail():1250` reconstructs selected original ground/road detail over a sampled cache and calls `cover_read()`
again. Merely caching a low-resolution final colour does not remove all look-specific shader work.

## A smaller rendering design to evaluate

```mermaid
flowchart TD
  I["Source textures + material recipes"] --> O["OFFLINE: expensive composition, normals, height and mipmaps"]
  O --> A["Shared baked material arrays"]
  M["Map bake"] --> K["Recipe IDs + compact spatial / road / boundary masks"]
  A --> G["RUNTIME BASE: height placement, ownership, recipe sampling, corner blending, light"]
  K --> G
  G --> P["Rendered world"]
  W["Current weather: small live material operation"] --> G
  Q["Optional local overlays: roads, markings, special coats"] --> P
```

The material ID selects data, not a different shader program for each recipe. Ground colour, normal/height and roughness
must be composed consistently; keep results unlit. Bake repeated static masks and recipe selection where they do not
depend on live visibility. Share the appearance consumer between world and room-floor renderers while keeping their
geometry, ownership and neighbour providers distinct. Remove the replaced procedural producer from shipped runtime
variants rather than retaining it as a hidden fallback.

Some exact visual rules need data beyond a single ID: current height mixes and top-three reduction are nonlinear;
blending finished colours alone will not exactly reproduce mixing source layers first. Preserve height/mask outputs,
world-space alignment, sharp-side barriers and normals, or bake the encountered transitions into spatial pages. Roads
need their actual routes/widths, and tiny position-seeded accents need masks or prepared variations. All this can still
be prepared offline. A per-room unique final image is a possible design, but its storage and resolution differ from
a small shared recipe library. Current reports of weather and discovery cannot be fixed permanently in those images.

## Splitting code, variants and passes are three different operations

| Split | What it buys | What it costs or cannot do |
|---|---|---|
| Smaller includes/functions | Ownership and readability | Includes still become one shader; no automatic reduction in samples, bindings or compile workload |
| Compile-time near/far/material variants | Omits whole feature graphs from a program; can reduce registers and bindings | More pipeline variants to prepare; keep the set bounded and avoid one program per recipe |
| Offline layers composed into textures | Runs expensive static work before play; gives runtime a small sampler/blender | Disk/residency, output resolution, compression and invalidation must be budgeted |
| Actual additional draw passes | Each pass can have fewer resources and a smaller program | Draws geometry again, processes/blends pixels again, and may repeat lighting, clipping and vertex work |
| Spatially limited overlay meshes | Roads/markings shade mainly their own strips; can be absent elsewhere | Geometry, seams, depth and ordering need one owner; they must follow terrain placement and visibility |

Godot's [Material.next_pass](https://docs.godotengine.org/en/stable/classes/class_material.html#class-material-property-next-pass)
renders the object again. It is not a continuation that automatically receives the preceding shader's material colour,
normal, height and roughness. Alpha blending lit output is not equivalent to mixing unlit surface properties and lighting
once. Screen-texture reads to emulate continuation can add copies and dependencies. A transparent overlay also changes
depth/sorting behavior. The existing `ice_coat.gdshader` demonstrates a deliberate special-purpose overlay; it does not
justify a full-screen snow, road, litter, grass and rock stack across every ring.

My recommendation to evaluate is a shared small opaque base with precomputed appearance, bounded compile-time far/near
variants, and additional passes only for local or truly independent effects. Keep weather in the base when it is a few
cheap operations on the same material properties. Test a road strip separately against a baked road mask; neither is
automatically cheaper. Godot Decal availability differs by renderer, so a Compatibility plan cannot assume that node
is universally usable. A road overlay must not independently reconstruct a second contradictory road layout.

## Work to precompute, simplify or omit from selected variants

| Work | Proposed treatment to measure | Preserve |
|---|---|---|
| Recipe decoding, mixture ranking, static state and accents | Bake material outputs and compact recipe/mask data | Authored ground identity and its visible patches |
| Three-tap hex tiling, broad/fine mixing and grain | Compose tileable appearances offline; keep only the minimal runtime repeat control that proves necessary | Close detail and large-scale variation; no obvious tiling |
| Static road stones, joints, ruts, kerb material and pool masks | Bake shared road surface/normal/height outputs, use spatial route fields or strip geometry | Width, direction, junction continuity and wet response |
| Far fine normals, parallax, tiny stones and grain | Omit before compilation in far variants, with a measured transition | Distant ground colour, road readability and silhouettes |
| Region/room boundary calculations | Precompute static masks/weights where possible; retain small necessary corner/edge evaluation | Sharp walls, water transitions and continuous corners |
| Mountain faces | A small dedicated face material/projection or prepared face data | Top-down textures must not stretch down near-vertical faces |
| Debug grid, zone and area overlays | Separate optional compile variants or bounded overlays | Features remain available when selected |
| Snow/wetness reports, ownership, cutaway and lighting | Keep a compact live consumer; cache only what is static | Live gameplay state, correct holes/cuts and day/light changes |

These are experiment candidates, not a decision that any named visual detail is unimportant. Choose removals from paired
close/far views and measured cost, not from shader line count alone. Existing older instruction/spill comments are dated
evidence, not a current compiler measurement.

## The reported Mac texture limit

The user reports a shader with more than 16 textures fails on an Intel Mac with Radeon Pro 5300M and 4 GB of graphics
memory. Newer main's FIX.996 and branch `docs/hardening-old-gpus` supplied the missing renderer/crash context while this
study was in progress. Their recorded Vulkan/MoltenVK run compiled the land variants in 52.7/55.5 seconds, then lost the
device with a GPU timeout during the first patch draw. The Compatibility run crashed in AMD's OpenGL program translator;
its shader is not identified. These are distinct from a demonstrated texture-count compile error. The planning branch
also counts 21 used texture inputs for live Compatibility land against a 16-unit fragment limit; that is source census
evidence of an additional binding problem, not proof it caused the recorded translator crash. The raw Mac logs were
not independently replayed or reanalysed by this study, and no new Mac run was taken.

Three quantities differ: bound texture images, sampler states (filter/address behavior), and layers inside an array.
Apple's [Metal feature table](https://developer.apple.com/metal/Metal-Feature-Set-Tables.pdf) lists Mac2 texture argument
entries at 128 and sampler-state entries at 16. In Godot's Compatibility renderer,
[GLES3 Config](https://github.com/godotengine/godot/blob/ed1daf0bf/drivers/gles3/storage/config.cpp)
queries GL_MAX_TEXTURE_IMAGE_UNITS. Engine features also use resources. Thus neither 4 GB of memory nor the GPU model
alone establishes the per-program material budget. Actual generated/linked stage resources matter, including driver
translation and whether sampler states are shared.

The existing 28-source-layer material uses two sampler2DArray uniforms, not 28 albedo sampler uniforms. A prepared
library can likewise hold many recipe layers behind a few bindings. The current sampled cache adds twelve explicit
uniforms for its three levels before other maps; its levels/channels are a useful packing target if a spatial cache
remains. Keep semantically different filter/address requirements correct when packing; integer IDs and validity masks
must not accidentally interpolate like colour. An atlas needs gutters and valid mipmaps; arrays have their own layer
and memory limits. Binding count, texture operations per pixel and memory residency all need separate budgets.

For each supported renderer, inspect generated vertex/fragment resources and compile the actual near/far/weather
variants under the target limit with headroom for engine bindings. Test the affected Mac itself: an arch compile cannot
prove a macOS driver limit is fixed. Splitting into passes can solve a per-program resource limit, but compare the added
draw/bandwidth cost against arrays, packed maps, removed feature graphs and spatially restricted overlays first.

## Evidence and next experiment

The earlier `<storage>/bake-model/switch/FABLE-COVER-BAKE-DESIGN.md`, section 1, explicitly closes PERF.33's shared
ground/state pictures because the existing 28-layer ground array supposedly already is that array. The source check
disproves that equivalence: the installed arrays hold source materials, not composed recipe outputs. Its concern that
floors, roads and noise stay aligned across room boundaries is real, but does not disprove prepared materials. Preserve
shared world-space coordinates, transition masks and height/normal semantics rather than treating recipes as arbitrary
room-wide pictures. The same document's runtime cache avoids repeating the main graph at every screen pixel, but still
compiles and executes the expensive producer during play; the Mac's first-patch timeout makes that distinction practical.

Main's newer PERF.15 refinement does call for genuinely small sampled and floor variants, and moves cover decisions
to a precomputed field. That field (which layers and how much) differs from baking their finished material mixtures:
it removes selection work but still needs a material sampling/composition consumer. Keep those two bake outputs distinct
in the design. Splitting the existing cache's three output passes into different shaders is another valid experiment:
it can omit calculations unused by each output, unlike splitting every visible terrain pixel into extra overlays.
It reduces watchdog exposure only if individual GPU submissions are also bounded; three shaders submitted together
do not establish a safe command-buffer duration. No instruction/branch ceiling alone proves GPU speed or safety.

No runtime source changed and no new shader was timed here. The current implementation and offline alternative are
separated above. First build one offline-composed material pair and the minimal shared consumer; compare a mixed corner,
road junction and steep face at close and far views. Record cold compile time, generated resource counts, warm land GPU
time, residency and streaming. Then compare a local road overlay if it can remove additional global work. Both the
look and the actual failing Mac backend belong in the proof before expanding the library to all recipes.
