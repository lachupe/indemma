---
id: "FIX.996"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "8d093aa866 2026-12-08"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.996 — macOS Intel release crashes at start-up in the shader warm-up (SIGILL, MoltenVK pipeline compile), MacBook Pro Radeon Pro 5300M
## Goal and scope

The macOS release (Intel Mac) crashes at start-up. A tester (2026-12-08) sent a macOS crash report: SIGILL (`ud2`, trap number 6) on the main thread in the game's own engine code; a worker thread sits in `vkCreateGraphicsPipelines` (MoltenVK pipeline compile), the others wait on a lock. That is the shader warm-up (`ShaderWarmup`, begun in `StartupWatch.begin_warmup()`).

Machine: MacBook Pro with a Radeon Pro 5300M, 16 GB, macOS 14.7.1, Intel x86-64 native build (`godot_macos_release`), `libmumecore_godot.dylib` loaded. The Mac has two adapters (an Intel integrated GPU beside the Radeon, the user, 2026-12-08), which the report does not say apart: which one the engine opened is unknown. `RendererChoice` decides per adapter (Mobile on an integrated GPU, Forward+ on a discrete one), so on this Mac the choice, the renderer file and the warm-up's per-device records may belong to a different adapter than the one that renders; Mobile and Compatibility were not tried. The binary has no symbols, so the trapping line (a `CRASH` macro, source line 0xcc4) is not named; no Godot log was sent.

Goal: the game starts on this Mac, by (a) naming the failing call (the log, or an unstripped build) and fixing it, (b) a renderer that is safe on this GPU class by default, (c) a crash at start-up making the next start take the safe renderer, and (d) a way to choose the renderer in the launcher (below).

Fact and owner: renderer choice per adapter, `RendererChoice` (`src/runtime/render/renderer_choice.gd`); launcher start in `src/runtime/launcher/launcher_run.gd` (the launcher itself runs Compatibility).

## Acceptance

- The game logs which adapter the engine opened and which `RendererChoice` judged, and they agree on a two-adapter Mac.
- The tester's Mac starts to the map with Auto, and with Forward+ and Mobile chosen by hand.
- A start that crashes before the first frame is not repeated on the same renderer.
- A failed pipeline compile in the warm-up is reported and skipped, never a trap.

## Validation

Needs the tester's Mac (or any Intel Mac with a discrete AMD GPU). Ask for: which adapter the log names, the game's log of the crashed run, About This Mac, and a retry with `renderer/rendering_method` set to `mobile`, then `gl_compatibility`, in the game's `renderer.cfg`. Not testable on the test machine (Linux).

## Decisions and evidence

- The launcher does not offer a renderer choice today: `launcher_run.gd` starts the game "as it is today" and runs only itself on Compatibility. The Graphics dialog needs a started game, so a start-up crash cannot be worked around from inside the game. Wanted: a launcher setting (Auto, Forward+, Mobile, Compatibility) that writes the game's `renderer.cfg` before the start.
- Crash report: kept by the user (Downloads, "Indemma Crash report.rtf", 2026-12-08).

- Second crash report (2026-12-08, same Mac, 09:27 against 09:20): the SAME trap, same offset in the engine (64271567), main thread. This one carries a kernel triage: five times "mach_vm_allocate_kernel failed within call to vm_map_enter", and the memory summary shows MALLOC 14.1 GB, TOTAL 15.2 GB of virtual memory on a 16 GB Mac (the first report: TOTAL 15.1 GB). So the likelier cause is memory exhaustion, not the pipeline compile: an engine allocation failed and the engine's own check trapped; the pipeline compile thread seen in the first report may be only what ran beside it. The cause is the game holding about 14-15 GB at start-up.
- Lead (not checked): the memory budget (docs/current/world-streaming.md, "The memory budget", ADR 0244) is the least of the 8 GB ceiling, half the physical RAM, and half of what is available; the available-RAM reading is `/proc/meminfo` on Linux and "unknown" elsewhere, where the low-water bound does not apply. On macOS the budget may therefore be bounded only by the share, and the game's own memory beside the rooms (`ProcessMemory`, shaders, warm-up, the native core) may not be read at all. To find out: what the game holds at start-up on this Mac by kind (the log, or Activity Monitor), and whether `indemma/memory/cache_ram_mb` set low (say 4096) in `renderer.cfg` starts it.
- Acceptance added: the game stays under about half of the RAM of a 16 GB Mac at start-up and in play, and a failed allocation is a message, not a trap.
- The tester reports the shader warm-up stops at 79 % both times (user, 2026-12-08). Suspect: the big land shader. A MoltenVK compile of one very large Forward+ shader (SPIR-V to Metal source to the Metal compiler) can take several GB of memory at once, which fits the failed `vm_map_enter` and the 14-15 GB of the two reports. To check: which kind the warm-up shows at 79 % (`data/render/warm_kinds.json`, ShaderWarmup's log), and the land shader's size per variant (the PERF.38 branch bakes the far land to rings and the PERF.15 plan cuts the ground's shaders: the same shader). Workaround for the tester: Mobile or Compatibility (`--rendering-method mobile` or `gl_compatibility` on the command line wins over `renderer.cfg`).

## Logs from the tester's Mac (2026-12-08): the land shader against the AMD driver, not memory

The tester sent the game's logs and a third crash report (Radeon Pro 5300M, OpenGL 4.1 ATI-5.5.17, Vulkan 1.2.334).

- **Forward+ (Vulkan through MoltenVK), the log of the crashed run:** `LandBake: the shader variants compiled in 52712 ms`, `LandBake: the viewports' format 36`, then `Couldn't wait for Vulkan fence (VkResult error -4)`, `VK_EXT_device_fault not available`, `Vulkan device was lost` at `drivers/vulkan/rendering_device_driver_vulkan.cpp:3268` (`command_queue_execute_and_present`). Line 3268 is the line number inside the trap of the first two reports (`mov edx, 0xcc4`), so those crashes were this: the GPU was lost while the land bake's pass ran; the main-thread trap is the engine's reaction to a lost device. Before it the warm-up record says "the last start died in or right after the pass; tried again (off after 2)".
- **Compatibility (OpenGL), the third report:** SIGABRT via `__stack_chk_fail` inside `AMDRadeonX6000GLDriver`: `ppilTranslate` / `glrUpdateCtxSysFragmentProgram` / `gpusLoadCurrentPipelinePrograms`, called from `glDrawElementsInstanced` (GLEngine). The driver's own translation of a fragment program overran its stack when the first draw needed it, so the same shader fails in AMD's OpenGL driver too. This run got further (map loaded, long frame 0 of 4331 ms) before it died.
- **The earlier memory reading is withdrawn.** The kernel lines about `vm_map_enter` are the same five lines in every report and the third report's process held 5.5 GB, so they are not this process's cause; the 14-15 GB of the first reports is unexplained, not the cause.
- **Suspect, now two drivers agreeing:** the land fragment shader (the LandBake variants and the land's draw) is too big or too complex for the AMD Radeon Pro 5300M drivers on macOS in both renderers. Not yet tried: Mobile (its variant of the land shader is smaller).
- **Direction:** the ground's shaders cut down (PERF.15 plan, slices 1 and following, and the baked far rings of PERF.38), and a safe land-shader variant chosen for this adapter, plus the launcher's renderer choice. The tester's log also shows the warm-up guard working: a start that died in the pass is retried, then the warm-up is turned off.

## The terminal output names the cause: a GPU timeout in the land bake's first draw (tester, 2026-12-08)

Terminal output of a Vulkan run on the Radeon Pro 5300M (the pasted command ended at `--rendering-method`, so which method ran is not certain):

`LandBake: the shader variants compiled in 55498 ms` / `[mvk-error] VK_INCOMPLETE: Error writing pipeline cache data: Failed to write 4 bytes to output stream! Wrote 0` / `LandBake: the viewports' format 36 (read as it is)` / `[mvk-error] VK_TIMEOUT: Lost VkDevice after MTLCommandBuffer "vkQueueSubmit MTLCommandBuffer on Queue 0-0" execution failed (code 2): Caused GPU Timeout Error (kIOAccelCommandBufferCallbackErrorTimeout)` then the fence error and `Vulkan device was lost` (line 3268), then `illegal hardware instruction`.

So the crash is macOS's GPU watchdog: one command buffer, the land bake's first chunk draw (256 x 256 texels, three passes, the land shader's few hundred texture reads a pixel), ran longer than the driver allows, the device was lost and the engine trapped. Compiling was done (55 s) before it. Not memory, not the compiler. Also seen: the MoltenVK pipeline cache cannot be written (a file or folder it cannot write; separate, harmless here but the cache never fills).

- Fix direction: the bake's unit of GPU work must stay far under a watchdog: smaller chunks or a split of one chunk over frames, measured per adapter (a first chunk timed, the size cut when it is slow), and the bake never first-drawn with a large chunk; where a chunk cannot be made short the land draws live (`land_detail` off). Never a trap on a lost device: report it and restart the renderer on a safe setting.
- Test for the tester: `land_detail="off"` under `[indemma]` in `renderer.cfg`, then `low`.
- The land study (2026-12-08, `<storage>/bake-model/switch/LANDBAKE-STUDY.md` section 2.4) found that the first patch drawn is always the coarsest level's chunk: 66,049 vertices and 65,536 pixels a pass, three passes in one frame (`land_bake.gd:363-365` and `:391-403`), the largest single submission the game makes.
- The bounded patch draw (one pass a frame, the finest level first, a chunk's size from the measured time of the last) is being built on a worker branch as piece 1 of the study's build plan (PERF.15, "Refined 2026-12-08"). It removes the largest single GPU submission, which is the confirmed cause of the device loss on Vulkan. It does not explain or address the about 15 GB every Vulkan run held on that Mac, which still needs the start-up memory by kind from it, and nothing on our machines can prove the fix on the Mac.

## What runs on the tester's Mac, and corrections (tester and his assistant, 2026-12-08)

- **A working combination:** Mobile (`--rendering-method mobile --rendering-driver vulkan`) with `--warm-up=off` and `land_detail="off"` in `renderer.cfg` got past the warm-up, loaded the map (The Dwarven Halls of the Blue Mountains took about 56 s to build, one frame 19.6 s), chose a connection on the start screen and ran about 17,000 frames with long frames of at most about 1.2 s and no GPU timeout, the cache shrinking with "0 frames evicted". Three settings changed at once, so which of them avoided the device loss is NOT known; the next tests change one at a time (Mobile alone; Mobile with `land_detail="off"` alone; Mobile with `--warm-up=off` alone).
- **Retracted:** "the pipeline cache cannot be written". The cache exists (`~/Library/Application Support/indemma/vulkan/pipelines.mobile.amd_radeon_pro_5300m.cache`, 32 MB, updated during the run, 116 GiB free); the `mvk-error ... Failed to write 4 bytes` lines were seen in Terminal only and may be one-off.
- **Corrected:** crash report 3 (Mobile, 09:55) holds 14.4 GB MALLOC and 15.5 GB total like the two Forward+ reports (15.1 and 15.2 GB), while the Compatibility report held 5.5 GB: every Vulkan run held about 15 GB on this 16 GB Mac, the OpenGL run did not. The size by kind is unknown; the immediate fault is still the lost device.
- **Open, separate:** after loading, the HUD does not take clicks or scroll, and the profile name field could not be written to, while the world keeps updating. Whether it is an input fault on macOS (mouse or keyboard events, a Retina scale mismatch, focus when started from Terminal) or only the long frames is not known; to ask: keyboard movement works? one HUD click works? File as its own FIX once confirmed.
- **Reproducing:** only a Mac with this GPU reproduces it. Wanted: an instrumented build that logs the time of each land-bake chunk draw and of each synchronous mesh readback (`get_faces`, `generate_triangle_mesh`) and the adapter and driver opened, so one run on the tester's Mac gives the numbers against the watchdog limit.

## Evidence kept, commands, next tests (2026-12-08)

- **Kept:** `<keep>/mac-crash-1208/` (README, `original/` the files as sent, `text/` plain text of the three crash reports and the terminal output, `zip/` the Compatibility `godot.log`, the Forward+ `godot2026-12-08T09.39.09.log` and the `.ips` of the Compatibility crash).
- **Machine:** MacBook Pro (Intel x86-64, Radeon Pro 5300M plus an Intel integrated GPU, 16 GB, macOS 14.7.1); build release 0.1.0 (code-2026.12.06-1, world-2026.12.06-1), Godot 4.7.2 stock macOS template, stripped (no symbols; a symbolized build with a stored dSYM per release is not filed).
- **Run results:** Forward+ (Vulkan 1.2.334, MoltenVK) died every start (GPU timeout in the land bake's first draw; the traps at line 3268 of `rendering_device_driver_vulkan.cpp`); Compatibility (OpenGL 4.1 ATI-5.5.17) got further and aborted inside `AMDRadeonX6000GLDriver` (shader translation); Mobile died once in a synchronous mesh readback (`floor_clear.gd:90`), then ran with `--warm-up=off` and `land_detail="off"`.
- **Commands (tester, from Terminal):** `"$HOME/Library/Application Support/indemma-game/indemma" --rendering-method forward_plus|mobile|gl_compatibility --rendering-driver vulkan` (the command line wins over `renderer.cfg`); `--warm-up=off`; `renderer.cfg` under `[rendering]` `renderer/rendering_method="mobile"` and under `[indemma]` `land_detail="off"` (section name from the code, not tried on a Mac).
- **Next tests, one at a time:** Mobile alone; Mobile with `land_detail="off"` only; Mobile with `--warm-up=off` only; Forward+ with `land_detail="off"` only; for each: the game's `godot.log`, the terminal output, any `.ips`; and after loading: keyboard movement works? one HUD click works?
- **Related:** FEAT.556 (a Minimum preset, applied before the first start on fragile adapters), FIX.994 (the readbacks; the planned landing is held behind the PERF.38 proof), PERF.15 and PERF.38 (the land shader and the baked far land). The planning session for old-GPU hardening (docs/plan/hardening-old-gpus-draft.md on branch docs/hardening-old-gpus) takes these facts; its plan decides the common route.

## The input problem: a lead, and the user's decisions (old-GPU planning session, 2026-12-08)

- **Lead, from the code (not confirmed):** the game holds the pointer by design while the mouse turns the view (`MouseLook`, `src/runtime/world/mouse_look.gd`): always in first person, in third person by default. The pointer is hidden, HUD clicks go to the middle of the screen, the pointer cannot leave the window, and Escape frees it. The user's screenshot of the Mac's first playing run shows first person with the crosshair. So "the HUD takes no clicks, I cannot scroll or resize the window behind" may be the pointer capture, not a fault. FIRST question for the tester, before any other: **does Escape give the pointer back, and do the HUD clicks work after that?** (The profile name field not taking text may be a separate matter: ask whether a click into it showed a cursor.)
- **The Mac booted:** the user's screenshot of the run that played shows Kizdin Crafts, first person, about 10 fps (104 ms a frame). The settings of that run are not known to me; the run the tester's assistant verified was Mobile with `--warm-up=off` and `renderer.cfg` `land_detail="off"`, likely the same run (unconfirmed).
- **The lowest bar (the user, 2026-12-08):** "We need to set the lowest bar, i think this radeon is fine to be it." Recorded as ADR 0292 on the planning session's branch. That Mac's limits (plan section 2.0): macOS OpenGL 4.1 allows 16 textures a fragment shader on every Mac; the live land on Compatibility uses 21, so the Compatibility land cannot be bound correctly on any Mac whatever else is fixed; MoltenVK on that card: 128 textures and 16 sampler states a stage, 4 GB graphics memory.


## Handoff / resume

Branch `claude/fix-996-patch-draw-bounded-09038f` (piece 1 of `<storage>/bake-model/switch/LANDBAKE-BUILD-PLAN.md`, the hardening plan's S5). What it does:

- **One submission is bounded.** Godot submits every viewport drawn in a frame in one command buffer (`RenderingDevice._execute_frame`), and main drew all three pass viewports of a 256-texel chunk in one frame, the coarsest level first. Now a frame draws one pass viewport, or a tile's three passes together only when that level is measured and the three predicted passes fit `BUDGET_TARGET_MS` (4 ms). The unit of validity is 64 texels (`CHUNK`); a tile is 1, 2 or 4 units across, chosen from the level's measured GPU time (the smallest while unmeasured, at most twice the size measured).
- **The planner is pure:** `src/runtime/world/land_bake_plan.gd`, ruled by `tests/land_bake_plan_smoke.gd` (fast). The first submission is one pass of the finest level's smallest tile (a calibration); only finest tiles are drawn until a time is in; each coarser level is first drawn only after every finer level is measured, and only when its first pass is predicted under the ceiling (work = pixels x 1 + vertices x 12, fitted on the test laptop, errs high).
- **Measured:** each pass viewport has `viewport_set_measure_render_time` on, so the engine captures `vp_begin_<rid id>` / `vp_end_<rid id>`; LandBake reads them from `RenderingDevice.get_captured_timestamp_*` once every drawn frame (`RenderingServer.frame_post_draw`); a draw whose stamp never comes is dropped as unmeasured after 12 frames. Matching is by a learnt offset (`LandBakePlan.match_stamps()`): the first stamp gives captured index minus the frame the pass was drawn in, and a stamp then goes only to its viewport's draw at that frame, so a lost stamp costs one reading, never a shift. `viewport_get_measured_render_time_gpu` cannot serve a viewport drawn once (the engine's `timestamp_vp_map` is cleared every frame). `stats["levels"]` keeps per level the last, mean and worst GPU ms of a pass, draws and unmeasured; `cost_words()` adds how many frames late the times arrive and the frames that drew a whole tile. Lines: one a level for its first pass over the target, one when the queue empties (with the fill time), one on a stop, one when the driver gives no GPU time.
- **Ceiling:** two passes in a row of a level's smallest tile over `BUDGET_CEILING_MS` (250 ms), one past `BUDGET_HARD_MS` (1,000 ms), or a first pass predicted over it from steady readings stop the bake through the one teardown Land detail off uses (`LandBake.drop()`); nothing is kept across starts. Where the driver gives no GPU time (six passes of a level and no reading), the bake does not stop: it bakes at the smallest tile, one pass a frame, for good (bounded by construction, about 1/48 of main's first submission), with one line. Not done: "off after two trips across starts" (the shader warm-up's record is a crash marker keyed by device, not a few lines to share).
- **Measured on the test laptop** (Intel ARL integrated, Vulkan, Mobile, Low, room 7014), 256-texel tiles: a pass about 40 ms at level 0, 98-118 ms at level 1, 345-412 ms at level 2 (66,049 vertices): about 0.53 us a pixel and 5.2 us a vertex. Main's first coarse chunk is therefore about 1.1-1.2 s of GPU in one submission on this class of GPU. GPU times arrive 2 frames late. Compile of the two variants: 239, 533 and 554 s cold under load, 7.8 s with a warm cache.
- **Proof run on the branch** (same laptop, warm shader cache, run folder fix996-fc-final4 in the storage scratch, commit 6cccbecd4): all 768 tiles of the three levels baked in 2,304 passes, 2,305 frames and 231.1 s from the queue's start, no stop, ring 0 drawing from the levels. GPU ms a pass at 64 texels (last/mean/worst): level 0 2.09/2.24/4.38, level 1 3.23/3.97/9.38, level 2 7.07/11.81/21.51; worst single pass 21.5 ms (main: about 400 ms a pass, three in one frame). Unmeasured 0 at every level; stamp offset learnt 1, never re-learnt; readings 1 frame late (read on frame_post_draw). Three passes a frame never taken here (level 0's three passes predict about 7 ms, over the 4 ms target). Three over-target lines (one a level). A run with the readings forced off (frame_cost_probe --bake-blind) printed the no-GPU-time line once and baked all 768 tiles at the smallest tile, one pass a frame, no stop. No seam at the 64-texel units in the picture.
- **Unverified:** the Mac (Radeon Pro 5300M): whether MoltenVK gives captured timestamps, and a pass's cost there. The next tester run's log carries the lines above.

## S10: the warm-up compiles only what is needed (branch claude/warmup-needed-only-eb5db8, 2026-12-08)

`ShaderWarmup.pick()` decides, for the settings, the start's place and the adapter's record, which kinds a start compiles and when; the `needs` of `data/render/warm_kinds.json` name, by material, the place a shader is drawn in and whether it is heavy (facts row `start.held_kinds`).

- **The place call.** The start room is known only in `StartupWatch.finish_load()`, and that runs only after the load's held set is through (`may_open_view()` waits for `holding_load()`), so no place can decide the held set. So no kind bound to a place is held at all: the land, the sea and the horizon (outdoors) and the cave shell (underground) wait for the tail. What the first view really draws is still compiled before it is shown by the view's own hold (blind or hidden) on a cold start, as before. The start room's place is the drawn sky of the first room (`RoomSky.look_sky_of() == underground`, the `room.sky` owner); it puts that place's kinds first in the tail and the other place's last.
- **By cost.** The land (`world_terrain`, `terrain_land`) and the floors (`terrain`) are heavy: never in the held set on an adapter with no clean start on record (`SafeStart.verdicts()` "ok"); on a proven one held after the light kinds; each heavy shader's material made alone and waited for before its kind is put on the stage, one kind a batch.
- **By setting.** No kind of the shipped list is switched by a Graphics row: water reflections are a uniform of the same water shaders, the volumetric sky is a sky shader the warm-up never compiles, Natural land light is a define of the land bake's sampled variant, and Land detail switches the land bake's two variants. Those two variants were compiled twice: by the warm-up's provider (`LandBake.warm_materials()`, only with Land detail on) and by `LandBake.warm_step()`. The warm-up's copy is deleted; LandBake, created only where Land detail is on, is their one owner. The `setting` need ({key, off}) stays for a kind that comes to need it.
- **Every shader made only when picked.** The warm-up's provider made a material of every spatial shader of the shader folder at once in the held set, whatever the kinds (`WarmMaterials.all()`). Now the provider makes only the materials the set or the tail asks for (`WarmMaterials.of()`), and the folder's other shaders' sources are compiled in the tail (`ShaderWarmup.unlisted()`), never in the hold: no kind PERF.18 counted is dropped.
- Not checked: the Mac. The land bake still compiles its own variants from the terrain's first frame (`LandBake.frame()` → `setup()`), inside the view's hold where that is still running: the land study's sessions own when that starts.

## Proof on the Mac: the list for the release of 2026-12-09 evening

The tester has had no build with the fixes: the last release is v0.1.0 (2026-12-06) and every piece landed on 12-07 and
12-08. The user, 2026-12-09: "We will build a release after main phase of todays bughunting, sometimes this evening".
That release is the proof run. In this order, one change at a time, the game's `godot.log` sent after each:

1. Update through the launcher and press Play, touching nothing. Expected: the game reaches the map and takes input. The log's
   start line names the Radeon Pro 5300M as the adapter the engine opened, renderer Mobile, preset Minimum, written by the
   adapter rule (`data/render/adapter_rules.json`).
2. From the same log: the land bake's lines (GPU ms a pass per level, "LandBake: all baked ... s" or a stop line, or "no GPU
   time" where MoltenVK gives no timestamps), and the frame rate in a town.
3. In the launcher's Graphics panel choose Mobile with the preset one step up (Laptop): starts?
4. Forward+ by hand: starts? If it dies, start again touching nothing: the safe start must come up one step safer and say so.
5. Compatibility is NOT expected to work on this Mac (the land needs 21 textures, macOS OpenGL gives 16; FEAT.566): one try,
   the log, no more.

Acceptance against the lines above: 1 proves "starts with Auto" and the adapter line; 3 and 4 prove "Forward+ and Mobile chosen
by hand" or show the safe start doing its work. The ticket closes on 1 to 4; a red step becomes its own ticket under the goal
row "Old GPUs". Left open elsewhere: the start ladder FEAT.565, the plain land FEAT.566, the start record FEAT.567, start
smokes FEAT.568, the minimum-spec text FEAT.569, symbols FEAT.570, the readbacks FIX.1001, the land bake off after two trips
FIX.1002.

## Current work 2026-12-15

The bounded drawing change merged in `34e6e92917` and warm-up work followed in `8d093aa866`. The Intel Mac startup, adapter and fallback checks above still need the target hardware.

## Audit 2026-12-20

Recorded verified ancestor `8d093aa866` (`34e6e92917`, bounded drawing/warm-up) and staged `live` pending Intel Mac hardware checks 1-4.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
