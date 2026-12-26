---
status: current
checked: 2026-12-26
---
# Performance track plan (2026-12-19)

Active plan for Goal 4 (Performance track), building on [loading-track.md](loading-track.md),
[room-build-track.md](room-build-track.md), and [shader-track.md](shader-track.md).

## Laptop measurements, 2026-12-26

The laptop session supplied both runs requested after the [earlier handover](performance-handover-1226.md).
No manual run is pending. Evidence in `<storage>/topics/performance-laptop-1226/`, particularly the two
`tour.txt` and `godot.log` pairs, and the 12-26 rows in `logs/`. Both used 7f443584cd, offline, Forward+,
laptop preset, uncapped, AC and balanced power, with other applications open and heavy swap use.

| Measure | First run (0113) | Second run (0128) |
|---|---:|---:|
| Loading / settled, seconds from start | 479.7 / 742.2 | 24.1 / 296.1 |
| Tile preparation for 3,095 tiles, seconds | 261.5 | 262.2 |
| Tile facts elapsed / reported reads, seconds | 88.2 / 13.9 | 89.2 / 13.4 |
| Game RSS + swap at settled, MiB | 2,544 + 5,885 | 3,019 + 5,361 |
| Heap return time / net decrease in RSS + swap | 975 ms / 113 MiB | 801 ms / 53 MiB |
| East of Bree simulated output to display, median / p95 | 128 / 224 ms | 124 / 210 ms |

Stages overlap. Both report zero late model reads. In the second run, game swap rose from 352 MiB at
models completion to 5,452 MiB at tiles completion. Major faults and main-thread disk waits are real.
The logs cannot separate swapped pages from file-backed reads. The tour's I/O pressure is machine-wide.

Only the second run reached Bree 117635. About 40 seconds there included arrival. A full minute idle was
never recorded. The stay ran at 22.4 fps with GPU median 14.66 ms at scale 0.50. Frame median including
settling was 42.3 ms. All 56 sampled frames between 342 and 349 seconds were still filling. Median work
was 34.1 ms, including 30.5 ms running. The two script groups in the handover took 0.81 and 0.41 ms
respectively (median of each frame's summed scopes). These selected frames cannot verify idle savings.

Both walks advanced before quiet on 19 of 20 steps. In the second walk, 13 of 20 step frames had
`before.other` as the largest entry. The tour counts settle frames in walking fps without their time.
Both probes finished reporting and then needed termination. The renderer logged 49 and 57 null
index-array errors respectively. No measured cost is attributed to those errors.

### Next checks

1. Trace the step time inside `before.other` and room filling against output latency (PERF.50, frame budget,
   and PERF.205, step stalls). Preserve command and transcript priority under ADR 0463.
2. Separate tile preparation from graphics warm-up (PERF.131, laptop loading). Trace page-ins alongside
   the loaded-world accounting (PERF.169). Preserve preloading under ADR 0469.
3. Before any later repeat, ensure the first leg starts at spawn, record actual stay duration and room,
   and distinguish filling from rest. Check the global stay setting in `tools/perf_tour.gd`.
   No ticket reopened or closed on this evidence.

## Order since 2026-12-22

The user: "I am more interested in runtime speed, ram usually is ok", then "Go on with your plan." Speed comes first, memory where it stalls play:

1. **One laptop measurement of main**, standing and walking, with every frame's owners (ordered 2026-12-22, `<storage>/perf/trace-1222/`). Older laptop figures predate PERF.147 and the minimap fix, or ran with the graphics clock at 140 to 370 MHz.
2. What it names first: rooms built while walking (FEAT.664 slice 5), the standing frame's scripts (PERF.92), or triangles and overdraw (PERF.172, FEAT.321, PERF.178).
3. **Levels of detail**: plants are the Vegetation session's, ordinary houses the House kit's (proposed), models that stay PERF.172.
4. **Memory**: PERF.167 is built and lands. PERF.168 waits after its reviewed design, with PERF.169.

## Current checkpoint (2026-12-21)

The user on 2026-12-21: "take a step back to the general track and general question". The order, by evidence (`<storage>/perf/audit-1221/REPORT.md`):

1. **Memory.** The largest stutter source in the logged play: with 7.2 GB of the game in swap, 131 frames over 250 ms in one session, one and four in sessions without. PERF.167 (walls' facts, in work), PERF.168 (room table), PERF.169 (the rest), ADR 0453. About 2 GB held only by the drawn game has no name yet (Shaders track measures pipelines a start).
2. **One measurement of the current main**, on the laptop first: the East of Bree walk and the drawn triangles by class. 18 landed PERF tickets wait for one; it also says whether item 3 or 4 comes next.
3. **Building rooms while walking**: FEAT.664 slice 5, static room parts handed to the renderer without nodes.
4. **Foliage**: triangles and overdraw, FEAT.113 (the vegetation session owns every plant).
5. **The 46 ms GPU frame on an RTX 4070** (PERF.162): the tool to see it is in 0.3.0; it needs a log from that player.

Not worth a ticket's time now: levels for models drawn as scenes (PERF.65, 9,723 of about 9 M triangles at Bree), giving freed heap back (FIX.821, 0.14 GB), numbering rooms by place (no gain).

## Current checkpoint (2026-12-20)

Five of the six queued tips are ancestors of main at `aff704927b`. The coordinator dropped the Laptop budget after a graphics settings conflict. The replacement preserves both the land mesh and character texture startup settings. It passed the landing gate (5 Godot tests and 13 Python modules) and handover check. Request `b9dbc175d5c8` awaits the coordinator's 8t bake.

The laptop session confirmed availability and the prior East of Bree setup (board replies `b0fe1203a596`, `ce92ebdadb39`). A one-shot watcher on the test machine sends the request once main contains all six tips. Check for a reply or an existing request before resending, especially after a restart or a changed SHA.

Compare with `090bf57072` (reported walking 21 fps on and 17.6 off, Loading 93 s and 69 s). The prior script explicitly set five switches. Set all six this time, including wall facts. The tour has its own settings file. Verify shader warm-up from the log. Treat historical differences as combined effects.

Wait for the tour and the user's manual test before deciding between static room chunks and baked ring-0 terrain. Distinguish initial login readiness from later zone transitions. The user's 2026-12-20 instruction to preserve instant zone entry supersedes the relocation wait in the original room chunk acceptance. The zone map already builds on a worker in ZoneController.

### Landed on `main`
- **PERF.139**: procedural prop prefabs (`prepare_props`), bridge look prep in Loading, shared glow/lamp/window meshes.
- **PERF.145 / GPU wall**: eliminated `FrameStats` → `hud.layout()` → `Minimap.place()` periodic thrash (`+397` draws, `+9–20 ms` `after.other` every 250 ms); enabled `dynamic_scale=true` on `Laptop` preset (`0.7 → 0.5` when GPU-bound). Laptop steady play improved from `56.6 ms / 46.1 ms GPU` to `~28 ms / ~19 ms GPU` (39–45 fps standing, 0 `>600`-draw spikes).
- **PERF.154**: removed `FrameBudget.Mode.HOLD` 50 ms arrival stall (instant zone entry under `PlayPacing`), deferred `WorldTerrain` ground-mask build on zone entry and first world entry (`ask_later()` + `StartupWatch`), preloaded `CultureFloors.pictures()`, guarded `KitWarmer` on `KitLoad.reader.closed()` (0 KitLoad errors).
- **PERF.153**: closed (P-core pinning proved harmful on 15 W balanced laptop profile).
- **PERF.18 + PERF.143**: root-caused laptop `room.attach` 833–923 ms freezes (`warm_up="off"` in laptop `renderer.cfg`, now fixed to `"on"`); fixed `ShaderWarmup.flags()` + skip logging; converted 8 per-node material allocations to shared `MaterialLibrary` entries. (Floor `ShaderMaterial` sharing via Godot 4 `instance uniform`s ruled out — 43 scalar uniforms + 6 neighbor arrays exceed Godot 4's 16-uniform cap.)

### Also verified on main at `aff704927b`
- **FEAT.664** (`feat/perf-switches-launcher-1219` @ `cb785594cf`, no bake): all 6 `PerformanceSwitches` enabled by default + **Performance options** in Launcher Graphics settings + `performance_switches.gd` in `export_presets.cfg`.
- **PERF.149** (`perf/149-frame-attribution-1219` @ `1b5d9eee90`, no bake): 16 `FrameBudget` scopes across boot and `before.other`/`after.other`.
- **PERF.150** (`perf/150-lazy-hud-windows-1219` @ `1248f106c7`, no bake): lazy-built `TextDialogs`, `TradeWindows`, and `SettingsWindow` (+ 5 pages), deferring 3,357 startup HUD nodes (`6,520 → 3,163`).
- **PERF.138** (`perf/138-loading-meshes-1219` @ `f6d8a09092`, no bake): extended `BarrierPreload` worker to build all 1,347 `NatureKit`, `ImportedPieces`, `TownKit`, and `CaveKit`/`WallKits` meshes with far levels during Loading before Play opens.
- **PERF.2** (`perf/2-pool-sizing-1216` @ `8e3853a32a`, standalone bake): unified memory-bounded bake pool sizing and shared `slot_charge.py` ledger.

### Awaiting bake

- **PERF.156** (`perf/laptop-budget-1220` @ `50907bb7d3`): Laptop polygon & overdraw budget (`land_mesh=2`, `model_textures=low`, halved `near` cover/grass caps in `distance_dial.json`, tightened `cover_plan`, `LOD_PIXELS["near"]=6.0`).

## Next stages (after landing & fresh measurements)

1. **Verify landed batch**: run off-screen laptop tour via `Laptop performance and shader tracks` + user manual test on laptop (`warm_up="on"`, all 6 switches on by default, `PERF.156` polygon budget, `PERF.150` lazy HUD, `PERF.138` preloaded meshes).
2. **Item 5 — `FEAT.664` slice 5 (`RenderingServer` room chunks)**:
   Hand static room geometry (floors, walls, shells, dressing, static props) directly to Godot's `RenderingServer` per spatial chunk instead of keeping thousands of scene-tree `MapRoomView` node trees (~1.15 MB/room in `FrameCache`), shrinking `MapRoomView` to only live interactive elements (doors, lights, mobs, labels, particles). Must preserve instant zone entry (no arrival hold).
3. **Item 6 — `PERF.142` (Ring-0 land tiles from bake)** and **`PERF.128`** (bake-time ready far LODs / mesh copies, replacing `PERF.138`'s Loading worker).
4. **Optional follow-up — `PERF.150` part 2**: lazy-build remaining Tier-1 HUD windows (`InventoryWindow`, `CharacterSheetWindow`, `SkillsWindow`, `LogSettingsDialog`, `LineFateDialog`, `GroupWindow`) if frame 0 / startup RAM still shows them.

## Topic acceptance

- Verify all six branch tips or their reviewed replacements on main before the combined tour. Reapply Laptop and confirm the effective settings. A legacy preset label alone does not establish that the new budgets ran.
- Compare the same Mobile East of Bree walk with dynamic scaling and balanced power. Record build, switches, shader warm-up time, total Loading, FPS, frame and GPU times, triangles, peak RAM and swap change. Separate warm-up differences from runtime gains.
- Check nearby scenery and walking by hand before choosing the next change. Keep network and transcript responsive and zone entry immediate. A faster tour with missing nearby scenery or an arrival hold fails.

## Rules and model levels of 2026-11-21, carried over from PERF.34

Copied word for word on 2026-12-22 from the overview ticket PERF.34 (performance programme), so that the ticket can close. Its findings and ticket map stay there as history. Later decisions win where they differ. The first text on the light versions, at the end, was replaced in part the same day by "a low-poly picture of their own".

### Rules of the programme (the user, 2026-11-21)

- Every PERF change comes with the load test tour (PERF.1) before and after, on the ThinkPad and on arch, its numbers
  in the ticket and in the tour's results table. "I want to know which moves improve performance and which do not."
- Things that never move belong to the bake; the overlay is the bake's input; one owner per thing (bake or game), nothing
  placed twice. Release-only bake steps (the merge) may stay off in development.
- Code-made geometry is replaced by pre-made models (LODs at import), not given LODs in code.
- Design calls go to a Fable adviser (recorded as decided by Fable); the floor's shader gets a full Fable review.
- No packed model file of our own: a release .pck does it; measure its effect only (PERF.19).

### Two levels, full and light (the user, 2026-11-21: "sounds solid")
The three tree levels (Graphics > Trees: classic = Kenney 62-456 faces, 2k = Evolution's remeshed copies, high =
trees_1119 ~11k) become two: **full** (balanced and full presets) and **light** (the laptop preset, and PERF.3's
stand-ins). No middle level: Godot's import LODs already make the distance versions (forest view 2026-11-20: 36.7 M
faces in view, 0.7 M drawn), and a hand-made middle set costs a third round of pictures and jobs (the old 2k copies
were remeshes, against the model rules). The Trees row becomes light / full; "2k" and "classic" retire with the
Evolution and Kenney trees (FIX.578's "only new trees" with it).
| Kind | Full | Light |
|---|---|---|
| big living trees | 10k (cap 12k) | 600-900, one per family |
| dead trees, snag | 6k | 300-400 |
| young trees, small fir | 6k | 300-500 |
| thicket, bushes / barrier walls | 1.5k / 3k | 200-300 |
| small plants | 1-1.5k | 100-150 |
| rocks, stones, scree | 1.5k | ~80 |
| fences, gate leaves | 3k | ~150 |
Forest view (2,130 trees, 2,941 thicket pieces): full ~23 M + 4.4 M faces before the engine's LODs (as today); light
~1.7 M + 0.6 M. Texture memory weighs more than faces: every Meshy model has a 2048 px texture (~3-5 MB on the GPU
compressed); the light models import at 512 px (~0.3 MB), the full keep 2048 unless PERF.21 says otherwise.

Light test from the low-poly pictures (2026-11-21): the thicket at 206 faces and the broadleaf tree at 846 are clean,
readable low-poly models (the low-poly picture is what makes them work); the tussock at 101 came out as spiky shards
(the user: "does not look good"; "full may be ok"): grass-like pieces use their full model on both levels (the tussock
1,127 faces), with the engine's LODs. Leafy masses' full models need ~3,000 faces (the open thicket at 1,325 broke into
shards, at 2,601 it closed up).

Light set results (2026-11-21, 28 light models + retries): every light tree, the rocks (at 100 faces, Meshy's least), fences,
stump, log, flower patch, leaf crown, thorn hedge, palisade gate good; the field gate needs ~300 faces (at 132
its bars broke). Full model on both levels where the light one failed (the user: "light fern from above looks so-so"):
tussock, fern, weeds, mushrooms (the user: "light mushrooms are unrecognisable"; 82 faces), wattle gate (its woven panel falls apart at 256). Weak full models to redo: the bramble mound and the
blackthorn (new pictures); wheat dropped for a code-made grain clump (thin stalks do not survive a mesh).

### The light versions: a low-poly picture of their own (the user, 2026-11-21)
The test of 2026-11-21 (Meshy meshy-t2.5 from the detailed pictures): the tussock at 1,127 faces is good; at 132
(tussock) and 325 (thicket) faces both came out crumpled, faceted lumps with the colour lost. So a light version is made
from a picture of its own, drawn low-poly, with our full version's picture given as the reference ("this is our full
version, we want this style of low-poly version of it"): docs/image-batches/2026-11-21-models-light.md, 29 light
models, one per family (one broadleaf for oak, beech, elm and ash...). Low-poly here only, by the user's word; the full
models keep the stylised hand-painted look. Supersedes "from the same picture" above.

### The light versions (the user, 2026-11-21; to confirm)
Every new model gets a light version, for the low graphics setting now and as the stand-in of PERF.3 later. Trees that
look alike may share one light model (e.g. oak, beech and elm one broadleaf; pine and fir one conifer) where it is
worth it. The rules of the model process stand (decisions, "Model look"; model-process: never cut, decimate or remesh),
so a light version is made from the same picture as its own Meshy job at a low face count (smart topology,
target_polycount), not cut down from the full one; it keeps the painted look, never the faceted Kenney one. Once the
light set exists, the Kenney Nature Kit ("classic", the laptop preset's trees today) retires too.
Proposed face counts: trees full ~11k (as trees_1119), light ~1.5k; bushes and plants full 1.5-3k, light 300-600;
mass side pieces (rock 82k, stone 92k, block 90k, thicket 162k, tuft 42k, reed 40k records in side_pieces.bin) light
only, 100-400: at those counts a 3k model would cost far more than today's code shapes.
