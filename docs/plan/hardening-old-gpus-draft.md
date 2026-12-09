---
status: history
checked: 2026-12-09
---
# Hardening for old and weak graphics hardware before the release (draft)

A plan, not a decision. Asked for by the user on 2026-12-08 after an older Mac crashed at start-up: "a little
consillium" on old cards' limits, safeguards against such crashes, a smaller and faster land shader, better reporting
and log collection, and the input problem. Written by a planning session from the code on main (3cc8e836f), the
tickets FIX.996, FEAT.556, PERF.15 and those named below. Nothing here is built; the numbered decisions at the end are
the user's.

Words: "the Mac" is the tester's MacBook Pro (Intel, Radeon Pro 5300M beside an Intel integrated GPU, 16 GB,
macOS 14.7.1). "Patch drawing" is the land bake in play (`LandBake`, Graphics > Land detail): the land drawn once into
textures round the camera, a chunk at a time. "Sampled land" is the shader that then draws the land from those textures.

## Status 2026-12-09: what landed, and where the rest lives

This plan is kept as the record of the reasoning (the crash, the limits, the shader counts). It is no longer a list of work:
every piece is landed or is a ticket. Where a section below says "proposed" or "not filed", this table wins.

| Piece (section 3 and 8) | State | Ticket |
|---|---|---|
| S7 start log line (adapter, driver, limits) | landed, nb1207n | FIX.996 |
| S6 no shader over 16 texture inputs (T2) | landed, nb1207n; ADR 0293 | PERF.60 |
| S3 Minimum preset, adapter rule, launcher Graphics panel | landed, nb1207p and nb1207x | FEAT.556 |
| S2 safe start after a death | landed, nb1207q | FEAT.556 |
| S5 land bake in small timed tiles | landed, nb1207r | FIX.996 |
| S8 no synchronous GPU readbacks | first part landed (FIX.994); the rest open | FIX.1001 |
| S10 warm-up compiles only what the start needs (T8) | landed | FIX.996 |
| Proof on the tester's Mac | waits for the release of 2026-12-09 evening | FIX.996 |
| S1 start ladder (T1) | open | FEAT.565 |
| S4 plain land for Minimum and Compatibility (T3) | open; the land shader's session | FEAT.566 |
| R1-R4 start record, launcher Copy and Send, intake (T4) | open | FEAT.567 |
| First start's preset from a launcher table | open; ADR 0298 | FEAT.573 |
| Input and output delay under one frame of 30 fps | open; ADR 0298 | PERF.64 |
| Start smokes on software drivers and the CI Mac (T5) | open | FEAT.568 |
| Minimum-spec text and first ring (T6) | open | FEAT.569 |
| S9 symbols per release build (T7) | open; the engine part needs our own templates | FEAT.570 |
| Land bake off after two trips across starts | open | FIX.1002 |

Section 6 (the input problem) is settled: it was a symptom of the failing renderer (the user, 2026-12-09); no ticket.
Section 9: every decision is answered: 1, 5 and 7 on 2026-12-08 (ADR 0292, ADR 0293, the land study), the rest on 2026-12-09 (ADR 0298); 9 is void (the track has its own session).
Section 10's texts are the filed tickets above; T2 became PERF.60 and T8 landed as S10.

## 1. What is known about the crash (from FIX.996; nothing guessed)

| Run on the Mac | What happened | Evidence |
|---|---|---|
| Forward+ on Vulkan (MoltenVK) | The land's shader variants compiled in 52.7 and 55.5 s. Then the first patch draw ran longer than macOS's GPU watchdog allows: `VK_TIMEOUT: Lost VkDevice ... GPU Timeout Error (kIOAccelCommandBufferCallbackErrorTimeout)`, "Vulkan device was lost", and the engine trapped (SIGILL). | the game's log and the terminal output, FIX.996 |
| Compatibility (OpenGL 4.1, ATI-5.5.17) | Map loaded, then the AMD driver overran its own stack translating a fragment program at an instanced draw (`glDrawElementsInstanced` > `gpusLoadCurrentPipelinePrograms` > `ppilTranslate`, `__stack_chk_fail`). Which shader it was translating is not named. | crash report 3, FIX.996 |
| Mobile on Vulkan, defaults | Died while rooms were built: a GPU timeout in a synchronous mesh readback (`floor_clear.gd`, `mesh.get_faces()`, reached from `map_props.place`). This is FIX.994's subject. | the coordinator, 2026-12-08 |
| A later run the same day: Mobile, warm-up off, land detail off (the user, 2026-12-08) | Started and played: first person in a dwarven hall, about 10 frames a second (104 ms a frame). | the user's screenshot, 2026-12-08 |
| Mobile on Vulkan, warm-up off, `land_detail="off"` | Ran: map loaded (one frame 19.6 s), about 17,000 frames, no device loss. Three settings changed at once; which one matters is not known. | tester, FIX.996 |

So: **the confirmed cause on Vulkan is a GPU timeout: one piece of GPU work that runs longer than macOS allows. On
Forward+ it is the first patch draw; on Mobile a synchronous mesh readback during room building. Not a compile
failure and not a texture-count limit; memory is not excluded** (every Vulkan report held 14 to 15.5 GB on the 16 GB
machine, the OpenGL one 5.5 GB; the size by kind is unknown). The first two Forward+ reports died round the warm-up's
79 % with the same "device lost" line, so it is one loss at different moments. The Compatibility crash is a second, separate fault in the AMD
OpenGL driver whose shader is unknown (the land is the suspect, unproven). All three point at the size of single
pieces of GPU work. The Radeon was the adapter opened (the logs: "Using Device #0: AMD"). The build was release 0.1.0
on Godot's stock macOS template, stripped, so no report names a source line. The evidence is kept at `<keep>/mac-crash-1208/` on the edit machine. Still open: which of the three settings
is needed; what the memory is; why every Vulkan run held about 15 GB on a 16 GB machine (the OpenGL run held 5.5 GB); and
the input problem (section 6).

The warm-up's own guard worked on the Mac ("the last start died in or right after the pass; tried again (off after 2)").
It guards only the warm-up pass; the patch draw that killed the device is outside it.

## 2. Hardware limits

### 2.0 The lowest bar (the user, 2026-12-08, ADR 0292)

"We need to set the lowest bar, i think this radeon is fine to be it." The bar is the tester's Mac. What its drivers
report, read on 2026-12-08 from the public hardware databases (reports by other owners of the same card; the tester's
own numbers come with piece S7) and from Apple's tables:

| Limit on the bar machine | Vulkan through MoltenVK (Forward+, Mobile) | OpenGL 4.1 (Compatibility) |
|---|---|---|
| Textures a shader stage may read | 128 | **16** (80 over all stages, 16 in the vertex stage) |
| Sampler states a stage | **16** | with the texture |
| All resources a stage | 159 | |
| Largest 2D texture; array layers | 16,384; 2,048 | 16,384; 2,048 |
| Uniform buffer; fragment uniforms | 65,536 bytes | 4,096 components (1,024 vectors) |
| Colour targets a pass | 8 | 8 |
| Compressed formats | BC yes; ETC2 no; ASTC no | S3TC yes; BPTC (BC6, BC7) not listed |
| Graphics memory | 4 GB (one heap of 4,278,190,080 bytes) | the same card |
| RAM, system | 16 GB, macOS 14.7.1 | |
| Time one piece of GPU work may run | a watchdog, seconds, not documented | not known |

Sources: vulkan.gpuinfo.org report 35836 (Radeon Pro 5300M, macOS 14.7, MoltenVK); opengl.gpuinfo.org report 8164
(Radeon Pro 5600M, macOS 13, the same driver family; no macOS report of the 5300M exists there); Apple's OpenGL
Capabilities Tables (every Mac GPU listed reports 16 fragment texture units); Apple's Metal Feature Set Tables (128
textures and 16 sampler states a function from the Apple3 column on; "all Metal 3 devices support at least the Apple7
column"; that table no longer lists Intel Macs, so that the 5300M is a Metal 3 device is **unverified** there, while
the MoltenVK report gives the same 128 and 16).

What the bar means for us, as rules to design to (proposed; each needs the user's yes, decision 5):

| Rule | Bar | Where we stand |
|---|---|---|
| Texture inputs a shader, Compatibility | 16 less the engine's own (count **unverified**; plan for 12) | land live 21 used: **over**; every other shader 7 or fewer |
| Texture inputs a shader, Forward+ and Mobile | 128 by the driver; 16 as our own ceiling, for the oldest Vulkan drivers and for compile time | land 30 to 42: inside the driver's limit, over our ceiling |
| Sampler states a shader | 16 | Godot shares a small fixed set of samplers among a material's textures (**unverified** in the source); the land ran on Mobile on the bar machine, so it is inside |
| Texture size; array layers | 8,192; 512 (half the bar, the figures of older Macs in Apple's table) | largest ours: land levels 2,048; ground arrays 28 layers |
| Compressed textures | BC1 to BC5 everywhere; BC6 and BC7 only where the driver lists them | to check: whether any shipped texture is BC6 or BC7 and what Compatibility does with it on a Mac |
| Graphics memory | 3 GB of the 4 | not measured on the bar machine |
| Process memory | 8 GB of the 16 | about 15 GB on Vulkan there: **over** (FIX.821) |
| One piece of GPU work (a draw, a readback) | far under the watchdog; our own budget until it is measured: 250 ms | first patch draw and a mesh readback: **over**, both killed the device |
| First start to the map | to set once measured | land variants alone compiled 52 to 55 s |
| Frame rate on the lowest preset | to set (decision 11) | 10 frames a second in a dwarven hall on the first run that played |

Three lines of the bar are broken today: the Compatibility land's texture count, process memory, and single pieces of
GPU work. The first two were not the cause of the crashes we have logs for; the third was.

Other relatively old cards, for comparison (vulkan.gpuinfo.org, reports named; Windows unless said):

| Card | Textures a stage | Samplers a stage | 2D size; layers | Formats | Graphics memory | Against the bar |
|---|---|---|---|---|---|---|
| Radeon Pro 5300M, macOS (35836) | 128 | 16 | 16,384; 2,048 | BC | 4 GB | the bar |
| Radeon Pro 5300M, Windows (38306) | no limit | no limit | 16,384; 8,192 | BC | 4 GB | above: the limits are macOS's, not the card's |
| Intel UHD 630, macOS (51069) | 256 | 16 | 16,384; 2,048 | BC | shared | same limits, slower; the bar Mac's second adapter |
| Apple M1, macOS (52951) | 256 | 16 | 16,384; 2,048 | BC, ETC2, ASTC | shared, 8 GB | same sampler limit; needs the arm64 packs (ADR 0278) |
| Intel UHD 630 (52950) | 200 | 64 | 16,384; 2,048 | BC, ETC2, ASTC | shared | above in limits, below in speed |
| Intel HD 520, 2015 (53581; old driver 46607) | 200 | 64 | 16,384; 2,048 | BC, ETC2, ASTC | shared | above in limits, below in speed; the old driver is Vulkan 1.1 |
| GeForce GTX 750 Ti, 2014 (25033) | 1,048,576 | 1,048,576 | 16,384; 2,048 | BC | **2 GB** | below the bar in memory |
| Radeon Pro 560, 2017 (38008) | no limit | no limit | 16,384; 2,048 | BC | 4 GB | above |
| Intel HD 4000, 2012 | no Vulkan report | | OpenGL on macOS: 16 units, 8,192, 512 layers (Apple's table) | | shared | below: Compatibility only |

Read from this: every Mac shares the two tight numbers (16 textures a shader in OpenGL, 16 sampler states in Vulkan),
whatever the card; on Windows and Linux the old cards are loose in limits and tight in speed and memory. So the bar
Mac covers the limits of the Macs and of anything newer; speed stays the ThinkPad's matter (ADR 0031); a card with
2 GB is below the bar.

### 2.1 The limits that matter

"Verified" means read on a named page or in our code during this session. Everything else is marked unverified and
must be checked (a number from the tester's Mac, or the document) before a rule test is pinned to it.

| Limit | Value | Where it bites | Source and state |
|---|---|---|---|
| Textures a fragment shader may use, OpenGL 3.3 core (the Compatibility floor) | at least 16 | Compatibility on any old card | OpenGL 3.3 spec minimum for `GL_MAX_TEXTURE_IMAGE_UNITS`; **unverified** here (page not read) |
| The same on macOS OpenGL 4.1 (AMD, Intel) | 16 reported | Compatibility on every Mac | verified: Apple's OpenGL Capabilities Tables and opengl.gpuinfo.org report 8164 (section 2.0) |
| Units Godot's Compatibility renderer takes for itself (shadows, sky, lightmaps, globals) | several, counted down from the top unit | lowers what a material may use below 16 | Godot reads `GL_MAX_TEXTURE_IMAGE_UNITS` from the driver (verified, `drivers/gles3/storage/config.cpp`); the reserved count is **unverified**; material textures are bound from unit 0 up with no check against the limit (**unverified**, from a summary of `material_storage.cpp`) |
| Textures a shader stage may use on Metal, first tier | 128 textures, 16 samplers | Forward+ and Mobile on Macs (MoltenVK) | verified: vulkan.gpuinfo.org report 35836 and Apple's Metal tables (section 2.0) |
| Vulkan required minimums (sampled images and samplers a stage, 2D size, array layers) | 16, 16, 4096, 256 | the oldest Vulkan drivers on Windows and Linux | Vulkan spec "Required Limits"; **unverified** here (page too large to read) |
| The time one GPU command buffer may run on macOS | not documented; seconds | any single heavy draw: the patch draw, a first frame of a large view | the error itself (verified in the tester's log); MoltenVK issue 2517 shows the same error, no limit stated (verified); the number is **unverified** and must be measured |
| A lost device or a driver crash | cannot be caught in the game | every safeguard must work from the NEXT start | Godot traps on a lost Vulkan device (verified, the tester's log: `rendering_device_driver_vulkan.cpp:3268`); no recovery documented (**unverified**, not found) |
| Compressed texture formats | BC (S3TC/BPTC) on desktop GPUs, Intel Macs included; ETC2/ASTC needed for an arm64 macOS export | Apple-silicon Macs, later | ADR 0278 (verified in the ADR) |
| Texture size and array layers | 16384 and 2048 on any OpenGL 4.1 / current Vulkan card; 4096 and 256 by the Vulkan minimum | the land levels (up to 2048), the 28-layer ground array | **unverified** numbers; our sizes are far below them |
| Uniform count | 1024 components at least in a fragment shader (OpenGL 3.3) | Compatibility only (the other renderers use one buffer) | **unverified**; our largest shader declares about 110 uniforms |
| Memory | no fixed limit; a 16 GB Mac was full | start-up on 8 and 16 GB machines | FIX.996 (15 GB on Vulkan), FIX.821 (11.1 GB at the start window on Linux) |

### 2.2 Every shader under `src/`, counted

Counted on main 3cc8e836f by a script that follows `#include`, `#define` and `#if`, once as Forward+/Mobile ("RD") and
once as Compatibility, and keeps only code reachable from `vertex`, `fragment`, `light` or `sky`. "Inputs" are declared
texture uniforms (arrays count their size; the engine's own textures come on top); "used" are those the reachable code
names. Branches count `if` and `?:`, so they are higher than PERF.15's table, which counts another way; lines and
inputs agree with it in order of size. 39 shader files; variants of the land are made in code (`LandBake.variant()`).

**Headline: only the land shader is over 16 texture inputs, in every variant and on every renderer. Every other shader
declares 7 or fewer.**

| Shader (variant) | Renderer | Inputs | Used | Uniforms | Lines | Branches | Loops | Read sites |
|---|---|---|---|---|---|---|---|---|
| Land, live (`world_terrain`) | RD | **30** | 28 | 110 | 3,639 | 586 | 45 | 162 |
| Land, live | Compatibility | **23** | 21 | 106 | 3,086 | 531 | 43 | 121 |
| Land, live, Natural light (`LAND_LIT`) | RD | **30** | 28 | 111 | 3,614 | 584 | 45 | 162 |
| Land, patch drawing (`LAND_BAKE`) | RD | **30** | 26 | 111 | 3,350 | 556 | 40 | 155 |
| Land, sampled (`LAND_SAMPLED`) | RD | **42** | 35 | 113 | 2,422 | 407 | 42 | 94 |
| Land, sampled, Natural light | RD | **42** | 35 | 114 | 2,397 | 405 | 42 | 94 |
| Floors (`terrain`, `terrain_land`, `terrain_cliff`) | both | 4 | 2 | 98 to 104 | 1,922 to 2,002 | 409 to 430 | 38 to 39 | 2 to 3 |
| Cave roof (`cave_shell_top`) | both | 7 | 5 | 69 | 401 | 56 | 5 | 12 |
| Ways (`way_piece`) | both | 7 | 5 | 20 | 250 | 32 | 0 | 16 |
| Rock (`rock_mass`) | both | 6 | 4 | 20 | 277 | 44 | 1 | 10 |
| Water (`water_reach`; `water_surface`) | both | 5; 3 | 3 | 37; 11 | 286; 213 | 19; 17 | 2 | 4; 3 |
| Models (`palette` and its four kin) | both | 4 | 2 to 3 | 18 to 24 | 213 to 305 | 27 to 41 | 0 to 1 | 2 to 4 |
| Sky (`sky`, `sky_volumetric`) | both | 1; 2 | 1; 2 | 33; 34 | 191; 268 | 13; 19 | 0; 1 | 10; 11 |
| The other 22 shaders | both | 0 to 3 | 0 to 3 | 0 to 30 | 5 to 131 | 0 to 15 | 0 to 1 | 0 to 6 |

What the land's inputs are: 22 world and room maps (heights, classes, masks, roads, cover tables, two 28-layer ground
arrays), 8 near-window and mountain pictures, and in the sampled variant 12 more: four textures (colour, bump, cover,
valid) for each of the three pre-drawn levels. The sampled variant has the MOST inputs because it is the full body
behind a define: it declares everything the full shader does and adds the levels.

Which limit each breaks:

- **Compatibility, land live (23 inputs, 21 used):** over a 16-unit driver before Godot's own textures are counted. The
  16 is verified for Macs (section 2.0), so the land cannot be bound correctly there at all. This is the renderer the
  weakest machines fall back to (`fallback_to_opengl3=true`), and it has no patch drawing, so it runs the largest live
  shader. To confirm from a Compatibility log on the Mac.
- **Forward+ and Mobile (30 and 42 inputs):** inside Metal's and current Vulkan drivers' limits, over the Vulkan
  minimum of 16 that the oldest drivers may report. Not the Mac's fault, a risk on unknown hardware.
- **Size and work per draw (all land variants, the floors):** the confirmed fault. The patch draw runs the 3,350-line
  variant with 155 read sites three times over a 256 x 256 chunk in one command buffer. The floors are small in inputs
  but about 2,000 lines and 400 branches for every floor kind, drawn instanced; they are a candidate for the
  Compatibility crash, not confirmed.
- **Textures:** none over a size or layer limit found. Memory is the risk, not size (section 7).

## 3. Safeguards against a crash at start

### What exists

- `RendererChoice`: Mobile on an integrated GPU, Forward+ on a discrete one, per adapter type; one restart; a method
  that died at once is not asked for again by Auto (`renderer.cfg.failed`, written by `run.sh` only).
- `ShaderWarmup`'s sentinel: a `warm_up.pending` file while the pass runs; a start that finds it counts a death for
  that adapter and driver, and after two turns the warm-up off for 24 hours.
- `LandBake`: draws live until its variants have compiled; no time cap; no guard on the patch draw itself.
- FIX.994 (branch at the gate, held behind PERF.38's GPU proof): the synchronous mesh readbacks moved off the frame.
  It changes both reads in `floor_clear.gd` to a triangle mesh built from arrays held on the CPU (the coordinator read
  the diff, 2026-12-08); not run on a Mac, and whether a read remains outside the helper elsewhere is not checked.
- Graphics presets Laptop, Balanced, Full; the dialog needs a started game. The launcher offers no graphics choice.
- Filed, not built: FIX.996 (name the adapter, safe renderer by default, a crashed start not repeated, a launcher
  renderer choice), FEAT.556 (a Minimum preset applied before the first start), FEAT.472 (watchdog thread, unclean-exit
  marker), FEAT.473 (the launcher notices an unclean exit).

### What Godot can and cannot do

A lost device, a driver crash and a watchdog kill end the process; no script runs after them. A shader that fails to
compile is logged and draws nothing, which a script could notice only by reading the log. So nothing can be caught at
the moment; every safeguard is a record written BEFORE the risky step and read at the NEXT start. A hang without a
crash can be ended by a thread of our own (FEAT.472).

### The gap

Three separate records (the renderer's `.failed` file, the warm-up's pending file, FEAT.472's planned marker) each
guard one step, and the step that killed the Mac has none. A player whose start dies gets the same start again.

### Proposed pieces

| # | Piece | Size | Before the release? |
|---|---|---|---|
| S1 | **One start ladder, one record.** A single owner writes "entering stage X" before each risky stage of a start (renderer up, warm-up pass, land variants compile, first patch draw, first world frame, first minute of play) and "start clean" after. The warm-up's pending file and the renderer's `.failed` file become stages of it; FEAT.472's unclean-exit marker is the same record. | 2 sessions, Opus (touches the warm-up) | yes |
| S2 | **Safe start after a death.** A start that finds an unfinished ladder comes up one step safer and says why on the start screen ("the last start stopped while drawing the land; started on Minimum"): first Minimum on the same renderer, then Mobile, then Compatibility; a clean start ends the row. Uses FEAT.556's preset; replaces FIX.996's "not repeated on the same renderer". | 1 session, Sonnet, after S1 and FEAT.556 | yes |
| S3 | **Minimum preset and the launcher's choice** (FEAT.556 with FIX.996's renderer choice): the launcher offers Auto, a renderer and Minimum, writes `renderer.cfg` before the start; a `--safe-start` flag does the same from a terminal. | 2 sessions, Sonnet | yes |
| S4 | **A plain land for Minimum and Compatibility.** A separate small land shader (heights, the classes' flat colours, the relief light, water level; under 8 inputs, a few hundred lines), the stand-in the sampled land already shows where no patch is drawn. Minimum and Compatibility draw it instead of the live land. Not designed in the land-bake study; its lead: once the far levels ship from the release bake (study slice 6, about 23 MB), the study's "placer" needs no RenderingDevice and no producer and could become this land, soft near the figure. Until then S4 is its own small shader. | 2 sessions, Opus; needs the user's look | yes |
| S5 | **The patch draw kept under the watchdog** (FIX.996's fix direction; the land-bake study's slice 1). In this order: a GPU time a chunk in the log first (no log holds one today); one pass a frame; the finest level's chunk first, never the coarsest (today the first chunk is the coarsest level's: 66,049 vertices, 131,072 triangles and three passes in one frame, the worst chunk the game makes); the chunk size chosen from the measured time of the chunk before; a far chunk's grid no finer than its texels; `land_detail` off where a small chunk is still slow. | 2 sessions, Opus | yes |
| S6 | **A rule test over all shaders.** One script (the one PERF.15 counts with, moved under `tools/`) run in the gate: no shader variant declares more than 16 texture inputs; the land variants are listed with their present counts as a ceiling that only falls (42, 30, 23) until section 4 brings them under. A rule over the tree, not a snapshot. | 1 session, Sonnet | yes |
| S8 | **No synchronous GPU readback in a start or in room building** (FIX.994, with `floor_clear.gd`'s reads): the Mobile death. A check forbids the calls outside the one helper. | FIX.994's branch plus half a session, Opus | yes |
| S9 | **Symbols for every release build.** The release keeps an unstripped engine or its symbol file per platform and version, so a crash report's addresses become lines without the tester's help. Three reports from the Mac named only an offset. | 1 session, Sonnet; the release owner | yes |
| S10 | **The warm-up compiles only what this start needs** (the user, 2026-12-08: "it warms up all shaders, even if they are not required"). Detail below. | 2 sessions, Opus (the warm-up's owner; aligned with PERF.18) | yes |
| S7 | **The adapter named in the log** (FIX.996's first acceptance line): which adapter the engine opened, the driver, the limits it reports (texture units, sizes), one line at start. | half a session, Sonnet | yes, first |

#### S10 in detail: the warm-up compiles only what this start needs

Read in the code (main 3cc8e836f): the warm-up takes every kind of the shipped list (`data/render/warm_kinds.json`, 86
kinds: 47 standard materials, 39 of our shaders) plus the player's own record (up to 256) and their twins, whatever
the settings and wherever the character stands. Only the land bake's two variants are left out when Land detail is
off. So a start in a dwarven hall on the lowest preset still compiles the sea, the waterfalls, the water with
reflections, the horizon and the full live land, and on a cold start the load waits for all but the twins. PERF.18
(Release train, at the gate) works on the opposite fault, kinds the warm-up misses; this piece must not undo it.

Proposed, three filters and one order:
- **By setting:** a kind whose feature is switched off is not compiled (water reflections, volumetric sky, Natural
  land light, Land detail, and with S4 the full land where the plain land is drawn). The list names the setting a
  kind needs; a kind with no such name is always wanted.
- **By place:** the start holds the load only for the kinds the first view draws (underground: no land, sea or
  horizon; outdoors: no cave shell). Everything else goes to the tail that already exists for the twins and compiles
  while the game is playable.
- **By cost:** the heavy kinds (the land's variants, the floors) compile one at a time and never inside the hold on
  an adapter with no clean start on record; the plain land (S4) is drawn meanwhile.
- **Order:** cheapest and most seen first, so a start that is cut short has the most use of what it compiled.

What it gives on the bar machine: a first start that compiles tens of kinds, not all of them; the 55-second land
compile out of the hold or gone (plain land); fewer chances to meet the driver fault before the first frame.

#### S3 in detail: the launcher offers the settings before the start

The user, 2026-12-08: "Launcher should offer to pre-select some settings". The launcher is the one place a player can
reach when the game itself does not start, and it runs on the Compatibility renderer, which started on the bar machine.

- **What it offers** (a "Graphics" panel; the user, 2026-12-08: "Not just minimal preset"): the preset (Auto,
  Minimum, Laptop, Balanced, Full) and under it the rows a player must be able to set before a start, each
  pre-filled from the preset and changeable on its own: the renderer (Auto, Forward+, Mobile, Compatibility), the
  shader warm-up (on, off), land detail (off, low, medium, high), render scale, frame cap, and the texture rows
  (model textures, characters, full textures). The rule for which rows: every row that only applies at a start, and
  every row that can stop a start. The rows that apply at once in play (shadows, props, trees, water, clouds) stay
  in the in-game dialog and follow the preset.
- **What is pre-selected:** on a first start, what the game would choose for this adapter (the launcher reads the
  adapter's name and vendor, which it can under Compatibility; the adapter's type it cannot, so "Auto" stays the
  game's own decision at its start). After a start that did not end clean (S1, S2): the next safer choice,
  pre-selected, with one sentence saying why. After a clean start: what the player last chose.
- **How it reaches the game:** the launcher writes `renderer.cfg` through `RendererChoice` and `GraphicsSettings`
  (the same owners the in-game dialog uses; no second writer), then starts the game. Nothing is passed as a flag, so
  the in-game dialog shows the same values afterwards.
- **First start on an adapter with no clean start on record:** the panel is shown open once, with the pre-selection
  and one line ("You can change this later under Game > Graphics"); the player presses Play. This is decision 2's
  proposed answer; with answer (b) the panel opens only for adapters on the fragile list.

Not proposed: a capability probe that draws test shaders at start. On the Mac the fault was a timeout in real work, not
a refused capability; a probe small enough to be safe would not have found it. The ladder finds it at the cost of one
dead start.

## 4. The land and floor shaders: PERF.15 against the Mac

PERF.15's refined plan (2026-12-07) stands. What changes is the order and three additions; the Mac case makes the
shader work a release matter and not only a frame-time one.

| PERF.15 piece | What it does for old GPUs | Game-only? | Order |
|---|---|---|---|
| Slice 2: the sampled land as its own small shader | Removes the 2,400-line, 42-input shader from every visible land pixel. With addition A it is the first land shader under 16 inputs. Shortens the 52 s compile. | yes | 1st of the shader work |
| Addition B: the patch-drawing shader split by pass | All three passes run the whole fragment today; the pass only picks the output at the end. A split helps unevenly (pass 2 needs none of the ground arrays' pictures, pass 1 the normals, pass 0 everything else) and does not by itself bound one submission: S5 does that. An optimisation after S5 and the cost table (land-bake study, 2026-12-08). | yes | after S5 |
| Slice 3, first half: floors by kind | Several small floor shaders in place of one of about 400 branches. Matters at once if the Compatibility crash proves to be the floors; otherwise frame time only. | yes | 3rd; moves up if the Mac's log names the floors |
| Slice 1: the cost table | Says which parts pay on the test machine. Not a condition for slice 2 or B any more: the Mac gives the reason. Still wanted before slice 3. | measurement | beside the above |
| Slice 3, second half; slices 4 and 5 | Floors from texels; the bake decides the ground; far land from the release bake. Bake changes or a look the user must pass. | no | after the release, as PERF.15 says |

Additions to write into PERF.15:

- **A. No shader over 16 texture inputs** (rule S6), and for slice 2: the three levels' twelve textures packed into
  texture arrays (one array a kind, a layer a level: 4 inputs for 12), so the sampled land declares about 12 inputs in
  all. To check in the slice: that `RenderingDevice.texture_copy` writes an array layer as it writes a texture today.
- **B. The patch-drawing shader split by pass**, as above: after S5, as an optimisation.
- **D. `changed()` requeues by rectangle** (study slice 4): today every held chunk (48/108/192 by Land detail) is redrawn
  from five callers, two of them while walking; a rectangle plus a two-cell margin.
- **C. No single shader holds the whole land logic.** Slice 2's shader is a new body; the live land remains only where
  nothing is pre-drawn, and S4's plain land replaces it on Minimum and Compatibility. Ceiling in S6's test: reachable
  lines of any land variant on screen.

Related and not changed by this plan: PERF.14 (room dressing off the main thread; its batched settle is coded) cuts
the long frames of room building, the same frames S8's readbacks sit in.

PERF.38's branch (far rings from pre-drawn texels) is the base of slice 2, as PERF.15 says; its GPU proof is still
asked for.

## 5. Reporting and log collection

### What exists

- A bug ticket from the game (`MapeditRequest.attach_bug_report`) carries `SystemReport` (versions, OS, CPU, RAM,
  adapter, driver, renderer, screen; no user or host name, no id) and `ErrorRing` (the last 12 engine errors, redacted).
  It goes to the Cloudflare requests Worker; skill indemma-intake-requests files it.
- macOS's own crash reports stay on the player's disk; nothing of ours collects them, and without symbols (S9) they
  name offsets only.
- The engine writes a log in the user folder (`godot.log` and dated ones). It holds MUME's text and the transcript (`print` lines), so it is
  personal data.
- Filed, not built: FEAT.472 and FEAT.473 (above), FEAT.504 (a Send button on the unclean-exit window, route
  `/v1/crashes`, under the data consent).

### The gap

Everything that exists needs a running game with a working HUD. The Mac's reports reached us as files sent by hand,
in three rounds, and the decisive lines were in the terminal, not in any file we collect. A start that dies leaves
nothing we can read without the player.

### Proposed pieces

| # | Piece | Size | Before the release? |
|---|---|---|---|
| R1 | **A start record without personal data.** A small file the game owns, rewritten each start: version and packs, `SystemReport`'s system and graphics lines, the adapter opened and its reported limits (S7), renderer, preset and the rows that differ from it, the ladder's stages with times (S1), the patch draw's chunk times (S5), the `ErrorRing` entries. No `print` lines, no MUME text, no paths, no names. This is what a report carries; the raw log is never sent by default. | 1 session, Sonnet, after S1 | yes |
| R2 | **The launcher shows and sends it** (FEAT.473 and FEAT.504 as one): after an unclean start the launcher says what stopped, shows the record's text, and offers Copy (to paste in a message) and Send. Send asks each time; nothing leaves without a click. The raw log is offered separately, with a line that it holds game text. | 2 sessions, Sonnet | yes (Copy first; Send if the Worker route is ready) |
| R3 | **The Worker route and intake.** `/v1/crashes` takes the record (size-capped, no links); the intake skill lists crash records grouped by adapter, renderer and last stage, and files one ticket a group, not one a report. | 1 session, Sonnet, with the Worker's owner | yes if R2's Send is |
| R4 | **The watchdog** (FEAT.472): no frame for 30 s writes what ran into the record and exits. Covers hangs, which the ladder alone reads as "still running". | 1 session, Sonnet | yes |

## 6. The input problem

As the coordinator describes it (2026-12-08; no ticket yet, it files a FIX once the tester answers): on the Mac, after
loading on Mobile, the profile name field could not be written to and the HUD took no clicks and no scroll, while the
world kept updating; the tester "could click in the walkthrough at the beginning". Not known: whether keyboard movement
worked, and whether it is a macOS input fault (focus when started from Terminal, a Retina scale mismatch between the
window and the HUD, mouse events) or only the very long frames (3 to 22 s on earlier runs). On the run that held the frames were at most about 1.2 s and the input was still dead, and
the tester "can't scroll or resize the window behind, stuck on the front one" (the built-in trackpad): so the long
frames do not explain it, and it is to be filed as a UI input fault of its own. That clicks worked before the map
loaded speaks for something the loaded game puts over the window or does to the mouse, and against focus at start; a
reading, not a finding.

A lead from the code (not confirmed on the Mac): the game holds the pointer by design while the mouse turns the view
(`MouseLook`, `src/runtime/world/mouse_look.gd`): always in first person, and in third person by default. While held,
the pointer is hidden, a click acts on the middle of the screen, the HUD gets none, and the pointer cannot leave the
window; Escape frees it. The user's screenshot of the run that played shows first person with the crosshair. So the
first question to the tester is: does Escape give the pointer back? If yes, the fix is small (the pointer is freed
whenever the profile or start screen shows, and the first-person hint names Escape); if no, it is a macOS input fault
and needs his log.

Read on main b7ac87b6e (2026-12-09): the small fix is already there. `CameraController.keep_map_pointer()` frees the
pointer every frame while a `DialogStack` dialog is open (FIX.677); the profile, login, account, offline and log-off
screens join it, and the first-person hint already names Escape. Since the profile name field took no typing while
that screen held the pointer free, the held pointer does not explain the Mac fault; the lead is now a macOS input or
focus fault. One gap: `StartScreen` is not in `DialogStack`. Questions for the tester: Escape; movement keys; can
anything be typed anywhere; started from Terminal or by double-click.

Settled (the user, 2026-12-09): "It seems the input problem happened due to slow application or crash of the
rendering system. next time the user started the application it worked". So the input fault was a symptom of the
failing renderer, not a fault of its own: no input ticket; the fixes for it are the ones for the crash (S2, S3, S5,
S8). The four questions to the tester are withdrawn.

Where it sits: with the crash, at the top. A start that reaches the map and takes no input is still a failed start, and
FEAT.556's acceptance already says "reaches the map and takes input". First step costs nothing: two questions to the
tester (does one HUD click work; do the movement keys work) and the screen scale from the start record (S7, R1). The
fix is sized after that answer.

## 7. What else a wider release on unknown hardware needs

- **A minimum-spec statement** on the download page: which GPUs and how much RAM we stand behind, and that below it
  the game starts on Minimum. Without one every weak machine is a bug report.
- **Start low on unknown adapters.** FEAT.556 names fragile adapters by list; a list is always one Mac behind. Safer:
  a first start on any adapter we have no clean start for begins on a modest preset and offers to raise it after a
  clean minute (user's decision 2).
- **First-run compile time.** The land variants took 52 to 55 s on the Mac and one frame of the map 19.6 s. The start
  screen must show that it is compiling and how far; slice 2 and addition B shorten it at the source.
- **Memory on small machines.** About 15 GB on Vulkan on a 16 GB Mac; FIX.821 measured 11.1 GB on Linux and has a
  branch at the gate. The memory budget reads available RAM only on Linux (FIX.996's lead). An 8 GB machine cannot
  start today; either FIX.821 lands or the minimum spec says 16 GB.
- **A test matrix with no Mac in the gate.** (a) A start smoke on a software Vulkan and software OpenGL driver for
  Mobile and Compatibility with Minimum: finds shaders that fail to compile or bind, not speed. (b) The CI Mac that
  signs the launcher (ADR 0278) also starts the game on Minimum for a few hundred frames and uploads the start record.
  (c) S6's rule test. None replaces the tester's Mac.
- **A small first ring.** The release to ten or twenty players with mixed hardware some days before the wide one, each
  start record collected (R1 to R3). The Mac's crash was found by exactly one such tester.
- **The fast fix path.** A fix reaches players as a delta (skill indemma-release); FIX.802 (builds not reproducible, so
  a delta re-downloads unchanged packs) decides whether a same-day fix is 5 MB or 140 MB. It should land before the
  first ring.
- **A freeze date for structural landings.** Slice 2, addition B and S1 change how every start runs; they need days of
  starts on real machines behind them before the wide release.
- **Old Windows and Linux cards without Vulkan** fall back to Compatibility by themselves and get the largest live land
  shader. S4 covers them; they are the same case as the Mac's OpenGL run.

Left out on purpose: a native Metal driver or a Metal shader pack (ADR 0269 decision 4 stays open; no evidence yet that
MoltenVK itself is at fault), Apple-silicon packs, the web.

## 7b. Reproducing the faults without the tester

| Fault | Reproduced here? | How |
|---|---|---|
| A piece of GPU work running for seconds (the cause of the device loss) | the condition yes, the kill no | Time every land-bake chunk draw and every readback (S5's instrumentation) on the slowest machine we have, the ThinkPad's integrated GPU, cold; a budget (250 ms proposed) turns "would die on the Mac" into a number that fails here. A software Vulkan driver makes every piece slow and shows the worst ones first. |
| The 55 s compile and the long first frames | yes | A cold start (shader and pipeline caches removed) on the ThinkPad; the warm-up's log gives the time a kind. |
| 15 GB of memory | partly | FIX.821 measured 11.1 GB on Linux. A run inside a memory limit of 8 GB (a control group) shows what a small machine does. The macOS-only share stays unknown. |
| The pointer held, the HUD dead | probably yes | Start to the profile screen in first person or third person with mouse look on, on any machine; a smoke asks whether the pointer is free whenever a screen that needs it shows. |
| Two adapters, the wrong one judged | partly | A hybrid-graphics Linux laptop, or the engine's adapter index flag on the test machine. |
| 16 textures a shader on macOS OpenGL | by rule | S6's count; no driver here enforces it. |
| The AMD OpenGL driver's crash in shader translation | no | Only that driver. A Mac is needed. |
| macOS's watchdog itself, MoltenVK's behaviour | no | A Mac is needed. |

A Mac of our own (the user's decision 13): the bar machine is the base 16-inch MacBook Pro of 2019; a used one is the
only way to have the AMD driver and the watchdog at hand every day. A rented Intel Mac in a data centre is a Mac mini
with Intel integrated graphics: the same macOS limits and watchdog on a slower GPU, without the AMD driver (prices
and availability **unverified**). Until then the tester's Mac with one command that runs a fixed diagnostic start and
leaves the start record (R1) is the test bench.

## 8. Order

Aligned with the land-bake study (`<storage>/bake-model/switch/LANDBAKE-STUDY.md`, 2026-12-08, a proposal for the bake
reshaping coordinator and the user): its slice 1 is S5 (step 4), its slice 3 is step 8 (the "placer", about 15 inputs,
after the far-rings branch lands), slices 2 and 4 are step 9 and addition D. The study's producer (the patch-drawing
shader) stays at about 27-30 inputs until the bake's ground field (PERF.15 slice 4) takes its work; it is never on
screen, so decision 5 asks whether the 16-input rule must hold for it before the release.

Sizes are sessions of one worker; "Fable" is review and design only. At most two workers at once (AGENTS.md
principle 3); the shader line and the safeguard line touch different files and can run side by side.

### Before the release

| # | Piece | Ticket | Who | Size |
|---|---|---|---|---|
| 1 | The tester's one-at-a-time runs (Mobile alone; with `land_detail` off; with warm-up off), a Compatibility log, the two input questions | FIX.996 | coordinator, no code | today |
| 2 | S7: the adapter and its limits in the log | FIX.996 | Sonnet | 0.5 |
| 3 | S3: Minimum preset, launcher choice, `--safe-start` | FEAT.556, FIX.996 | Sonnet | 2 |
| 4 | S5: the patch draw under the watchdog; S8: no synchronous readback | FIX.996, FIX.994 | Opus | 2.5 |
| 4b | S9: symbols kept for every release build | new (T7) | Sonnet | 1 |
| 5 | S1 then S2: the start ladder, the safe start after a death | new (T1) | Opus then Sonnet; Fable reviews the ladder's stages | 3 |
| 5b | S10: the warm-up compiles only what this start needs | new (T8) | Opus, after S1 (same file) | 2 |
| 6 | The input fix | new, after step 1 | by the answer | unknown |
| 7 | S6: the shader rule test | new (T2) | Sonnet | 1 |
| 8 | PERF.15 slice 2 with addition A | PERF.15 | Opus; Fable reviews the new body | 3 |
| 9 | Study slice 2, the cost table with GPU ms a chunk, then addition B if it pays | PERF.15 | Opus | 2 |
| 10 | S4: the plain land | new (T3) | Opus; the user's look | 2 |
| 11 | R1, R4, R2 (Copy), then R3 and Send | new (T4), FEAT.472, FEAT.473, FEAT.504 | Sonnet | 5 |
| 12 | The start smokes on software drivers and on the CI Mac | new (T5) | Sonnet | 2 |
| 13 | FIX.802, FIX.821 (already at the gate) | theirs | their owners | theirs |
| 14 | The minimum-spec text, the first ring | new (T6) | the user, coordinator | text |

About 26 sessions of work besides step 6. It competes for the two-worker limit with the bake track, which the user
ranked first ("one worker on edges, one on the split, each one small piece"). The coordinator's reading of its queue
(2026-12-08): steps 1 to 5 and 7 fit beside that track; steps 8 and 9 share the land shader and the test machine with
PERF.38's GPU proof and FIX.994, so they start only when the proof has ended and with the bake reshaping coordinator's
word, who owns PERF.15 and PERF.38. S8 waits for the same proof. So the freeze date (decision 4) holds for steps 1 to
7 and is at risk for 8 and 9. If it does not fit, steps 8 and 9 are what slips: with S3, S4, S5 and S2 the Mac
starts on Minimum without them, slower and plainer.

### After the release

PERF.15 slice 3 (floors by kind, unless the Mac's log moves it up), slices 4 and 5; the cost table; memory on macOS
beyond FIX.821; a Metal shader pack; Apple-silicon packs; raising the default preset by measured frame time.

## 9. Decisions for the user

1. **Do we promise old Intel Macs for the release?** Answered 2026-12-08: the tester's Mac is the lowest bar (ADR 0292):
   the game starts and is playable there on the lowest preset; full looks are not promised.
2. **How does a first start choose its preset on an adapter we do not know?** (a) Proposed: a modest preset on every
   unknown adapter, raised by offer after a clean minute; (b) Full looks by default and Minimum only for adapters on a
   list of known fragile ones (FEAT.556 as filed).
3. **What may a crash report send, and when?** Proposed: the start record only (no game text, no names), each time by
   a click on Send in the launcher; the raw log only by a second, explicit choice. Alternative: a standing consent
   under the data programme.
4. **The dates.** Proposed: structural landings (start ladder, new land shader, patch-draw split) frozen on
   2026-12-15; the first ring on 2026-12-17; the wide release 2026-12-22 to 25 as planned.
5. **"No shader over 16 texture inputs" as a standing rule.** Decided (the user, 2026-12-08, asked whether to always
   limit to 16): "Ok, lets do for 16 always". At most 16 texture inputs a shader on every renderer, Forward+ included.
   The land's variants stay exempt by name with ceilings that only fall, until section 4 brings them under. PERF.60
   enforces it as written; the ADR recording the rule lands with PERF.60.
6. **The plain land's look** on Minimum and Compatibility: flat class colours with relief light, no ground pictures.
   Accept in principle, to be judged on a picture.
7. **Order of the land work.** Answered (the user, 2026-12-08, land-bake study section 8): the bounded patch draw (S5)
   before all other land work, "Yes"; a GPU step in the release bake for the far land, "Yes" (stage C; and the lead for
   S4: the placer on shipped levels as the Minimum and Compatibility land); near detail taken from the patch, "Yes".
   Still open there: steep faces live or from a side view; a no-LandBake prototype after the release. Composed
   pictures: after the cost table, not before the release.
8. **Is the tester (or a second Intel Mac with an AMD GPU) available for a run a day until the release?** Every step
   above for the Mac is proven only there.
9. **Does the hardening work take a worker from the bake track before the release, and which?** Steps 8 and 9 need
   one Opus worker for about a week on the land shader.
10. **Must Compatibility work on the bar machine?** Its OpenGL allows 16 textures a shader; the land needs 21. Proposed:
    yes, through the plain land (S4); otherwise Compatibility is not offered on Macs.
11. **The frame rate that counts as "playable" on the bar machine.** The first run that played made 10 a second.
    Proposed: 20 on the lowest preset in a town.
13. **A Mac of our own for testing?** A used 2019 16-inch MacBook Pro (the bar machine), a rented Intel Mac mini, or the
    tester only.
12. Already open in PERF.15, unchanged: softer streets on the Laptop preset; a GPU step in the release bake.

## 10. Draft ticket texts (not filed, no ids reserved)

### T1. One start ladder: every risky stage of a start recorded before it runs, and a start after a death comes up safer

Goal: one owner writes the stage a start is entering (renderer up, warm-up pass, land variants compile, first patch
draw, first world frame, first minute) and "clean" at the end; the warm-up's pending file, the renderer's failed file
and FEAT.472's marker are stages of this record, not files of their own. A start that finds an unfinished ladder takes
the next safer setting for the stage that stopped (Minimum, then Mobile, then Compatibility) and says so on the start
screen. Fact and owner: new row "start stage record" in the registry.

Acceptance:
- A start killed in any stage comes up next time with a safer setting and one sentence naming the stage.
- Two starts never die in the same stage with the same settings.
- A clean start ends the row; the player's own later choice in the dialog is kept.
- The old pending and failed files are gone from the code; a check forbids writing them.

### T2. A rule test over every shader: texture inputs, with the land's counts as a falling ceiling

Goal: the counting script behind PERF.15's table lives under `tools/`, follows includes and defines, knows the variants
made in code, and a test runs it over every shader for both renderer families. Rule: no variant declares more than 16
texture inputs. The land's variants are exempt by name with their present counts as ceilings that may only fall; the
exemption list must be empty when PERF.15 slice 2 and T3 have landed.

Acceptance:
- A new shader with 17 texture inputs fails the gate with its name and count.
- A land variant that gains an input fails; one that loses inputs passes and the ceiling is lowered in the same change.
- The test reads rules, not a recorded table of today's counts for shaders under the limit.

### T3. A plain land shader for Minimum and Compatibility

Goal: a small shader of its own (heights, class colours, relief light, water level; under 8 texture inputs) drawn in
place of the live land on the Minimum preset and on the Compatibility renderer, so the weakest machines never compile
or run the full land. The sampled land's stand-in colours come from the same function.

Acceptance:
- On Compatibility and on Minimum no land material uses `world_terrain`'s full body (a check on what is bound).
- The land meets the rooms' floors without a visible height step; water stands at its level.
- The user passes the look on pictures of three places (open land, a coast, mountains).

### T4. A start record without personal data, shown and sent from the launcher

Goal: the game rewrites one small record each start (version, system and graphics lines, adapter and limits, renderer,
preset, ladder stages with times, patch-draw times, engine errors; no printed game text, no paths, no names). After an
unclean start the launcher shows it, offers Copy and Send (each Send by a click), and offers the raw log separately
with a warning. The Worker takes it at `/v1/crashes`; intake groups records by adapter, renderer and last stage.
Folds FEAT.473 and FEAT.504's first part.

Acceptance:
- A start killed at any stage leaves a record the launcher shows on the next start.
- A test feeds a record made from a log full of names, paths and game text and finds none of them in it.
- Nothing is sent without a click; with no network Copy still works.
- Intake files one ticket for ten records of the same adapter and stage.

### T5. Start smokes on software drivers and on the CI Mac

Goal: the game starts to a first world frame on Minimum under a software Vulkan driver (Mobile) and a software OpenGL
driver (Compatibility) in the gate, and on the CI Mac in the release workflow, each run keeping its start record.
Finds shaders that fail to compile or bind on a strict driver; says nothing about speed.

Acceptance:
- A shader that fails to compile on either software driver fails the smoke with the shader's name.
- The release workflow's Mac job uploads a start record whose last stage is "clean".
- A missing software driver is "not run" (exit 75), never a pass.

### T6. The minimum-spec statement and the first ring

Goal: a short text on the download page and in the launcher (GPUs and RAM we stand behind; what Minimum looks like;
how to send a start record), and a first release to a small ring of players with mixed hardware before the wide one,
with every start record read.

Acceptance:
- The text names a renderer, a RAM figure and the oldest Mac we have a clean start record for.
- Every ring player's first start has a record at intake; every record whose last stage is not "clean" has a ticket.

### T7. Symbols kept for every release build

Goal: each release keeps, per platform and version, what turns a crash report's addresses into source lines (an
unstripped engine or its symbol file, and the native libraries'), stored beside the release and never shipped; a small
tool takes a pasted report and prints the named frames.

Acceptance:
- The Mac's three reports of 2026-12-08 would have named the trapping line; the tool does so for a crash made on purpose.
- The shipped engine's size is unchanged.

### T8. The shader warm-up compiles only what this start needs

Goal: the warm-up's set is narrowed before it runs: a kind whose graphics setting is off is left out; the load is held
only for the kinds the first view draws; the rest compile in the tail while the game is playable; the heavy kinds
compile one at a time and never inside the hold on an adapter with no clean start on record. Fact and owner:
`ShaderWarmup` (the set), `data/render/warm_kinds.json` (each kind names the setting it needs, if any).

Acceptance:
- With a feature off, no kind that only that feature draws is compiled at start (counted by the warm-up's own log).
- A start underground holds the load for no land, sea or horizon kind; a start outdoors for no cave kind.
- Switching a feature on in play compiles its kinds then, without a frame over the long-frame limit on the test
  machine (a warning, not a gate failure).
- PERF.18's tour still compiles no pipeline in play after a warm start.

## Sources

The landing coordinator's account of 2026-12-08; FIX.996, FIX.994, PERF.14, PERF.38, FEAT.556, PERF.15 ("Refined 2026-12-07"), FEAT.472, FEAT.473, FEAT.504, FIX.821, FIX.802, FIX.818; ADR 0031,
0242, 0269, 0278; `src/runtime/render/renderer_choice.gd`, `shader_warmup.gd`, `graphics_settings.gd`,
`src/runtime/core/system_report.gd`, `error_ring.gd`, `src/runtime/world/land_bake.gd`, `project.godot`. Outside:
vulkan.gpuinfo.org and opengl.gpuinfo.org (the reports named in 2.0), Apple's Metal Feature Set Tables and OpenGL
Capabilities Tables, MoltenVK Runtime User Guide and issue 2517 (github.com/KhronosGroup/MoltenVK), Godot's `drivers/gles3/storage/config.cpp`
(github.com/godotengine/godot), read 2026-12-08. FIX.823, FIX.259 and FEAT.517 were checked and do not bear on this.
