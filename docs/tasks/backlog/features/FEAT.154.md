---
id: "FEAT.154"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.154"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.154 — Performance advisers 2026-10-29: shader variant defines and the draw-compile gate, import-cache pruning (813 MB main, ~68 GB worktrees), GPU time in the long-frame line

## Goal and scope

Three Fable advisers, started by the peer session mume-3a at the user's request, each fact-checked by Opus. The
reports are in storage/advice-2026-10-29/: shaders.md, assets.md and orthogonal.md, each with a -factcheck.md. These
items survived the fact-check. They are input to FEAT.136 (the PERF umbrella).

**Shaders**
- S-a: Run the in-play draw-compile gate (tests/shader_warmup_smoke.gd:531-534) in a tier.
- S-b: Make shader variants .gdshader define files. This removes the "code:" ids: 39 of the 41 recorded are dead
  LandBake hashes, which is why "38 could not be made" shows at every start.
- S-c: A Compatibility guard in WorldTerrain.surface_maps(): about 27 MB of mountain and ground packs load for nothing
  on web/GL. This is a line in FEAT.148.
- Weakened by the fact-check: the "truth set" (removing twins() gains less). The fast warm pass is mostly PERF.20
  already.

**Assets**
- No native cache, packaging system or VFS for now: the measured gain is nil.
- Order:
  1. FEAT.148 (A1, texture compression), plus a new import-cache prune tool (813 MB on main). A1 does not shrink the
     import cache on disk.
  2. PERF.3 KitModels with a bytes ledger, as its own task.
  3. FEAT.149.

**Orthogonal** (34 of 110 claims were wrong, mostly test arithmetic, so the gains are smaller than the report says)
- O4: hard-link or prune the worktrees' import caches. About 68 GB back; the disk is at 83%.
- O5a: the M2 bake item.
- O6: add the viewport's GPU time to the long-frame line.
- Already owned elsewhere: O3 is TEST.2 (FEAT.134), O5c is BAKE.7 (FEAT.133).
- Note: the nightly tier is not scheduled on this machine (no nightly_hour in the verifier config).

## Acceptance

Per item:
- S-a: a tier runs the draw-compile gate.
- S-b: no "code:" variant ids, and the start log no longer says "could not be made".
- S-c: Compatibility loads no mountain or ground packs.
- The prune tool and O4 give the disk back without breaking a worktree's first run (tools/worktree_setup.sh).
- O6: the long-frame line shows GPU time.

## Validation

Measure before and after (the PERF specs' probe rules). GPU runs off screen only with the user's OK.

## Decisions and evidence

- The nightly hour is the user's choice.
- O4 (hard links, or pruning other sessions' worktrees) must never touch another session's live worktree: ask first.

## The laptop's numbers (L1, 2026-10-29)

ThinkPad Core Ultra 7 255U, Intel ARL iGPU, 31 GB, Mesa 26.0.8; main da2126894. The report is in
indemma-knowledge/proposals/review-2026-10-28/performance/laptop-2026-10-29.md; the raw files are in
storage/laptop-channel/results/L1/.
- **Cold start: playable after 141 s, of which 136 s is the shader warm-up.** About 500 pipelines at about 265 ms
  each. This is the biggest item for laptops. The laptop's request L2 (a warm start) decides between caching and
  fewer variants.
- Walk through Bree and Fornost: p50 58-60 ms, p95 233-251, p99 356-396, max 701-769. 456-477 of 1,952 frames are over
  100 ms. The worst frame is always bree/approach/117395 (room dressing or draw); "draw" owns 772 of the 1,172 long
  frames.
- render_probe igpu: texture memory 1.9-2.5 GB by phase, against FEAT.148's estimate of about 5.3 GiB if everything
  were resident. vp_gpu p50 11-56 ms; v3_forest is the worst at 56 ms, p95 100 ms.
- The GPU was power-throttled in 80% of the samples.
- Peak RSS 6.7-7.2 GB, shared VRAM 3.2-3.3 GB.
- "0 could not be made" on all 7 Mobile runs; S-b's "38" is Forward+ on the desktop.
- Compatibility fails on the land shader (FIX.317). Walks log an opaque_material error (FIX.318).

## The laptop's L4 (2026-10-29 04:05): the warm-up branch measured, landed

storage/laptop-channel/results/L4/.
- Cold playable: 124.4 / 127.2 s with the twins after, against 136.7 / 136.5 s held. About 11 s (8 %) sooner. The tail
  is 163 pipelines in 21-26 s after the view opens.
- Warm: 21.7 / 23.3 s, no first-view hold. The walk shows no cost from the tail.
- The ~120 s is the driver's pipeline cache (user://vulkan and Mesa's cache). Without Godot's own shader cache, a start
  is only about 3 s slower than warm.
- **Open:** one warm start with the old held behaviour compiled everything again (494 pipelines in 55 s, its cache
  folders grew). The cause is not found; watch for it in later laptop runs.

## The laptop's L6 and L7 (2026-10-29 07:15-07:45)

storage/laptop-channel/results/L6, L7.
- **L6, after the mesh-copy fix (aa788086c):** the room.dressing burst at 117395 is gone (copy_reads=0). Overall
  frames over 250 ms and p99 hardly change (75 and about 370 ms).
  - What remains on a cold walk is first-time read-backs of imported assets: 65 meshes and 8 images in the walk, 378
    more during the load. The worst take 337-584 ms; at 117395 it is the image Way_Rock_Cut_Steps_Image_0.jpg.
  - A warm start skips them.
  - Done on branch perf/cold-readbacks (below, not landed).
- **L7, the cache check (e4eee0ee4):** every kept laptop cache file is whole, none too long. So on Mesa the lost warm
  start is not the Godot truncation bug.
  - On Intel/Mesa the warm start comes from Mesa's own disk cache. Without user://vulkan the start is warm (24.8 s);
    without Mesa's cache it is cold (171.7 s). Godot's file held only 1.4 MB after the game's quit.
  - L4's warm-2-held and L5's warm walks (Mesa's cache present, compiled anyway) stay unexplained.
  - Next check: Mesa's cache after each kind of end (MESA_SHADER_CACHE_SHOW_STATS=1), and its size limit.
- pipeline_cache_smoke@mobile can't run on the ThinkPad's Xvfb (no DRI3, so llvmpipe). It needs cage.

## Cold read backs cut (branch perf/cold-readbacks, 2026-10-29, not landed)

Godot 4.7.2 keeps no CPU copy of a loaded mesh or texture, and no loader flag does; but the GPU holds exactly the
imported file's data. `ImportedSource` (src/runtime/core/imported_source.gd) reads an imported mesh's `_surfaces` from its
.scn and decodes it as RenderingServer does, and a picture from its .ctex; GpuReadback asks it before the GPU
(arrays(), image(), copy()), on Forward+/Mobile and headless; `INDEMMA_READBACK_SOURCE=0` turns it off.
- Identity: tools/imported_source_check.gd on the desktop GPU (Mobile): 3422 of 3422 surfaces and 2146 of 2146
  pictures of every asset equal the GPU's read back bit for bit. room_fingerprint (with and without --kit) 0 of 3025
  rooms differ, space_dump --all 0 differences.
- Desktop cold walks (3 + 3, Mobile, Xvfb): GPU read backs since the start 437-450 -> 21; in the walk 59-67 in
  32-43 frames -> 15 in 7-8 frames. What is left is runtime meshes with no path (20 `ArrayMesh#`) and one
  `ImageTexture#`: no imported asset. The file reads cost `readback.source` 146-266 ms over a walk, at most 16-17 ms
  a frame (one 51 ms, beside a 328 ms kit.load).
- Rule: gpu_readback_smoke checks an imported mesh, its copy and a picture on a cold cache never take the GPU path.
- Laptop to re-measure: indemma-knowledge proposals/review-2026-10-28/performance/stutter-2026-10-29.md, section
  "cold read backs".
- Next if the laptop shows `readback.source` frames over ~50 ms: decode on a worker during loading (pre-fill
  user://cache/readback), and keep the 20 runtime meshes' arrays at their makers (GpuReadback.add_surface()).

## Kit files read off the main thread (branch perf/kit-threaded-load, 2026-10-29, not landed)

`kit.load` frames (a kit's model file and its textures read in the frame that wants it, inside room.dressing) now have
one owner, `KitLoad` (src/runtime/rooms/kit_load.gd): NatureKit, CaveKit (wall kits, low walls, door models) and TownKit read
through `KitLoad.scene()` (held -> at once; being read -> waited; never asked -> load(), counted "cold"); KitWarmer
decides what to ask for and BarrierPreload asks through `KitLoad.request()`. Found with a per-file log: most cold reads
were files KitWarmer had read and let go after HOLD_MSEC, because likely()'s wall-kit files and pieces were asked once a
map (the dwarven pillars at Fornost), plus the town pack, which no scan named. Now: let-go files are asked again,
warm_kit() also asks the town pack's pieces (behind every other read), the kits' own pieces stay held until taken, and a
room whose file is still being read waits for it up to 6 s (WAIT_READING_MSEC) instead of the main thread waiting
(0.8-1.8 s start-up frames in a first try: the read sat behind the start's shader compiles).
- Desktop, 3 cold walks each (Mobile, Xvfb, `long_frames_probe --places=bree,fornost`; storage/tmp/kitload/):
  kit.load frames 37/37/37 -> 36/37/37, worst 102/118/61 -> 19/14/18 ms, frames with >= 50 ms of it 2/2/1 -> 0,
  sum 238/228/113 -> 53/26/45 ms; frames over 100 ms 10/7/2 -> 14/1/5, over 250 1/1/0 -> 1/0/1, p99 87/78/74 ->
  93/67/74 ms (noisy; the over-250 frames are `spaces` and one 246 ms blocked room.dressing, no kit.load). Start:
  loading 31.5-39.3 -> 30.6-40.1 s, worst start frame 1002-1130 -> 952-1113 ms.
- Left in the walk: 1-3 cold reads of 14-19 ms (a way model, the mannish parapet of LowWallRun, an entrance prop).
- Look: room_fingerprint --kit (3025 rooms) and space_dump --all: 0 differences.
- Rules: tests/kit_load_smoke.gd (the kits name no model load of their own; cold/cached/used counts); the architecture
  ratchet's `kit_read` kind keeps load_threaded_request/get in KitLoad (RigPool's bodies are allowed, 3).
- Probe: long_frames_probe prints KITLOAD (walk kit.load frames, worst, sum, KitLoad's counts) and KITSLOW (each read
  of 10 ms or more, start or walk, how it came).

## Run-time meshes kept (branch perf/runtime-keep, 2026-10-29, not landed)

The 21 read backs left after perf/cold-readbacks were all made at run time: TownModel's parts (draped by Placement),
GroundWayBuilder's stones and ledge rock, GrowthStems' stems, RoomWaysBuilder.turned() stairs (Palette.mean_colour) and
WorldTerrain's noise picture (Walker.land_now()). `GpuReadback.made(tool)` / `add_held()` hold the arrays a surface was
made from; the first read works out what the renderer gives back on the CPU (`ImportedSource.held()`, bit for bit:
octahedral normals and tangents, made tangents, 8-bit colours); `keep_image()` keeps a made picture.
`INDEMMA_READBACK_HELD=0` turns it off (the base below).
- Desktop cold walks (3 + 3, Mobile, Xvfb): GPU read backs since the start 21 / 21 / 21 -> **0 / 0 / 0**; 21 held reads
  instead, at most 21-22 ms a frame for all file and held reads (55 once, as in the base's 59).
- Same look: room_fingerprint (with and without --kit) 0 of 3025 rooms differ, space_dump --all 0 differences;
  gpu_readback_smoke on the RTX (real read backs) and headless: held() equals surface_get_arrays() bit for bit.
- Gate: barrier_preload_smoke red once under the full gate ("made" 34 of > 40, start 26 s late), green alone; the same
  red came on perf/cold-readbacks and on FEAT.137's gate: timing, not this branch.

## Handoff / resume

Updated: 2026-10-29 CET
Done on branch feat/feat154-cache-prune: tools/import_cache.py (report, prune, dedupe --all-worktrees, ready/fill for
worktree_setup.sh) with tests/test_import_cache.py. Rules are in its docstring (no busy checkout, one checkout per prune,
dedupe is a dry run unless --apply). worktree_setup.sh now counts live files, so a pruned worktree still counts as ready.
Not yet applied to other checkouts: the coordinator decides prune per checkout and `dedupe --all-worktrees --apply`
(O4, ask before touching another session's live worktree).
Next action: O4 apply by the coordinator, then S-b, S-a and O6.

Shader warm-up, branch perf/shader-warmup (2026-10-29, not landed): the 54 twins of a start with no record (of 122
kinds, ~40 % of the pipelines) now compile after the first view opens (`--warm-twins=after`, the default; `held` is
the old way), and a set is cold by the shader cache's growth (ShaderWarmup.cold_by()). Off screen on the desktop: cold
playable unchanged (the held set's time is the big project shaders and the pool's waits, not the twins); warm pass
5.9 vs 12.5 s Mobile, 4.3 vs 6.4 s Forward+. Findings: indemma-knowledge/proposals/review-2026-10-28/performance/
shader-warmup-2026-10-29.md. The draw-compile gate (S-a) passes off screen on Mobile but fails on Forward+ on main's
behaviour too (1-2 pipelines at a draw, 21-45 asked: palette_cutout/canopy/both and code: kinds the shipped list
lacks): re-record the shipped list before S-a goes into a tier.
Next action: the laptop's A/B (cold, `--warm-twins=held` against the default, 2 each; and which cache saves the
time), then land or drop the branch.
2026-10-29 (desktop, branch perf/step-stutter, not landed): the laptop's two stutters (L1/L2).
- step.panel was RoomList.fit_words(): the room description cut to the card's width by dropping one letter a text
  shaping, ~600 shapings a Bree step. Now halved (fit_with()), ~11 shapings. Desktop walk, every panel update (229):
  median 6.5-7.0 -> 0.6-0.7 ms, p90 16-17 -> 0.8-1.1, max 47-60 -> 11-15, sum 2.0-2.3 s -> 0.19-0.20 s.
- room.dressing / kit.mesh's GPU wait is ArrayMesh.surface_get_arrays() and Texture2D.get_image(): each submits the
  frame's GPU work and waits for it (tools/gpu_sync_probe.gd: 27-29 ms with 30 ms pending; an upload 0.2 ms). Now one
  API, GpuReadback (src/core): arrays kept on the meshes the kit makes, every read back kept on the mesh and, for a
  model's mesh, on the disk (user://cache/readback); counted, named gpu.readback in the long-frame log; the
  architecture ratchet forbids a raw read back in src/ (kind gpu_readback). Walk: 280 -> 100 read backs (cold user://),
  23 in 10 frames with a warm user:// (base: 64 frames).
- Findings: indemma-knowledge proposals/review-2026-10-28/performance/stutter-2026-10-29.md. Next: the laptop re-measures
  (cold and warm walks, gpu_sync_probe on the Intel GPU); the ~60 frames with a first read back of a cold start remain.
2026-10-29 (desktop, branch perf/shader-cache-keep, not landed): why a warm start after play compiles again (L5, L4's
warm-2-held). Godot 4.7.2's pipeline cache save in play asks the size, a worker copies later; pipelines compiled
meanwhile make the copy VK_INCOMPLETE and the header names fewer bytes than the file holds, so the next start throws the
whole cache away. 12 of 42 saves of a desktop walk came out so. The engine's full-exit save is whole, but the game's
quit (QuitExit, a kill) kept the last save of play. Fix: QuitExit.mend_pipeline_caches() cuts such a file to its
header's size (the driver's whole entries, the hash matches: checked on 9 caught files); tools/pipeline_cache_check.py;
tests: io_queue_smoke (g), pipeline_cache_smoke@mobile (capture, xvfb; red without the mend, green with it). Not
explained: L5/L4 ended by a full exit, which was whole here. Findings and the laptop's L6 asks: indemma-knowledge
proposals/review-2026-10-28/performance/shader-cache-2026-10-29.md.
Next action: the laptop runs tools/pipeline_cache_check.py on L5's kept caches-cold-1 folder and the smoke (L6), then
land or extend the branch.
2026-10-29 (desktop, branch perf/dressing-uploads, not landed): the burst left at bree/approach/117395 (L5:
room.dressing 190/252/463 ms, readbacks=0, 133-405 ms drm_syncobj).
- Cause: Mesh.duplicate(). An ArrayMesh's copy reads every surface back (ArrayMesh._get_surfaces() ->
  mesh_get_surface() -> RenderingDevice.buffer_get_data(), _flush_and_stall_for_all_frames) and uploads it again.
  Room building copies kit trees per room palette (TerrainDressing.toned_mesh/canopy_mesh), rocks (NatureKit.as_rock),
  the fill's kinds (MapFiller.mesh_for), wall/cave kit models. GpuReadback counted none. Not big uploads: the copies
  are small (<0.1 MB each); room.dressing's 5-43 MB frames are kit texture loads (kit.load), unchanged here.
- Fix: GpuReadback.copy(), the one copy of a mesh: a mesh made through add_surface() (which keeps its LODs now) or
  GpuReadback.commit() is made again from the kept arrays, no GPU read; any other ArrayMesh is read back once and its
  later copies made from the kept surfaces. The ratchet's gpu_readback kind forbids a mesh's .duplicate() in src/.
- Desktop, 3 cold walks each: frames with a copy's read back 65 -> 9-10 since the start, 6-7 -> 0 in the walk;
  frame times unchanged on the RTX (p99 65-74 vs 64-72 ms, over 50 ms 116-211 vs 119-162). Look: room_fingerprint
  (3025 rooms, and 2870 with --kit) and space_dump --all: 0 differences. Findings: indemma-knowledge
  proposals/review-2026-10-28/performance/stutter-2026-10-29.md, "Bree's approach burst".
Next action: the laptop re-measures 3 cold walks on the branch (the 117395 burst; SUMMARY copy_reads= and uploads=).

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
