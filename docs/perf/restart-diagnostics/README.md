# PERF.158 — Why did the restart help?

20 December 2026. Compare the same camera and graphics settings across launches. The supplied 0.2.3 Linux RTX 4070 archive includes one gameplay launch and two launcher logs. The original measurements are in the user's logs.tar.gz and the analysis is in <storage>/perf/rtx4070-1220.md.

A cold start means the game cannot rely on previously prepared graphics work. Release shader baking (ADRs 0269 and 0413) does not supply every device-specific pipeline. [Vulkan pipeline caches](https://docs.vulkan.org/samples/latest/samples/performance/pipeline_cache/README.html) can collect reusable data as pipelines are created and initialize a later run from saved data. A pipeline created during this launch is already usable. Saving is for later reuse.

On this launch, warm-up reported 1,180 pipelines in 237.9 seconds. That includes 32.0 seconds of marker waits and 189.4 seconds of waiting for activity to settle. WorkerClock reads worker scheduling activity on Linux. It cannot attribute all that time to compiler work. The model stage runs concurrently. The game saved a 106.2 MB pipeline cache. A faster restart is plausible, but only a second log could show the difference.

All 511 retained long frames reported a viewport scale of 1.0. The archive lacks window dimensions and the optional per-frame pipeline counters. The final complete minute averaged 19.6 FPS with 46.06 ms median GPU time. The frame log retained only two minute rows, one incomplete. No saved pipeline file explains by itself why a settled scene got slower. Compare scene workload, settings, GPU time and memory at the same place.

## Reading the evidence

In Graphics, **VSync** controls synchronization with the display independently of **Frame rate cap**. VSync defaults to On and persists through preset changes. Off may produce tearing. The game applies changes immediately. The launcher writes the same preference for the next start. Godot reads its native display setting from renderer.cfg, so the off-screen runner's explicit disable flag can still override the saved preference.

- Match the `run` field in `user://logs/startup.jsonl`, `frames.history.jsonl` and `frames.jsonl`. The two frame streams rotate independently. Keep their `.1.jsonl` files too. Each history segment rotates at 4 MiB. No chat or player names are needed.
- The startup graphics row includes `extra.cache_check` when warm-up runs. Compare the previous stamp to the incoming shader file count and pipeline byte count, then inspect the counts after the pass. A count of -1 indicates unavailable data. The check tests engine, build, device, view and cache continuity. A match permits the background path when enabled. It cannot certify individual driver cache hits. The end-of-pass size can precede the final disk save. Check the game log for the save result.
- Each history row covers roughly ten seconds. The first closed frame establishes the time and draw counter baseline. Measurements start with the following frame. Memory fields ending in `_mb` use MiB (1,048,576 bytes). Compare `scale_ceiling` with the actual viewport `scale` to see dynamic reductions. `drawn_fps` uses frames actually drawn over elapsed time. The separate `frames` count covers only measured main-thread frames. `unmeasured` accounts for missing samples. Work and draw report wall time before and during drawing. Draw includes presentation waits. GPU percentiles are absent when no GPU samples exist. Display and workload counters are snapshots at the interval end. Pipeline counts are cumulative within a process. Look at their change across adjacent rows.
- Record the same room and camera immediately after loading, after the slowdown and again after restarting. Hold window pixels, render scale, lighting, preset, performance switches and camera still. Compare requested VSync with the mode Godot reports (0 disabled, 1 enabled, 2 adaptive, 3 mailbox), refresh rate and FPS cap. A driver or compositor can still affect presentation. See [Godot display modes](https://docs.godotengine.org/en/stable/classes/class_displayserver.html#enum-displayserver-vsyncmode).
- When GPU time climbs, check draw calls, primitives, viewport size, shadows and terrain work. When main-thread time climbs, check cached rooms, queues, node and resource counts, process RAM and swap. Process memory fields unavailable on the platform read -1. Compare detailed long frames near a spike. If those stay flat while the GPU slows, collect GPU timings by pass, GPU clocks and driver measurements separately.
- To isolate pixel cost, repeat a stationary sample at 70% render scale with dynamic scaling disabled. To isolate display synchronization, use a light scene and compare VSync on and off with the engine cap off. Change one setting at a time.

[Godot's shader baking documentation](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html#shader-baking) explains the distinction between exported intermediate shader code and a GPU-specific pipeline.

## Did the game warm different settings?

LauncherRun.play writes the graphics selection before starting the game. MapLighting reads the live settings when it enters the scene. The game's own fallback renderer and preset selection happens after that, before StartupWatch begins warm-up. On a direct first launch, check for a difference. The warm-up scope for screen-wide effects is intentionally retained across preset changes. Warm-up augments that scope with the live lighting groups and selects water, clouds and atmosphere from the live rows (ADR 0420).

Compare the graphics row's `display_at_warmup`, `scene_at_warmup`, `warm_enabled`, `warm_features` and `warm_groups` to each history sample. Check `chosen_words` against `shown_words` while a change is held for compilation. Check `lighting` and `shadows` against the independent `applied` flags read directly from the environment and sun. Those are scene properties, not proof that a particular GPU pass executed. Compare again after restarting without changing the preset.

## Arch launcher comparison

The packaged 0.2.3 Linux launcher ran twice on an RTX 3060 Ti with driver 620.70.06 on 20 December 2026. A separate profile started with empty game and driver cache directories. The virtual X11 display measured 2560×1440. The game window measured 1280×800 on both launches. The launcher chose Full, Forward+, 100% scale, high terrain and water, volumetric clouds, all tree shadows, four cascades and an unlimited frame rate. The game recorded the Full warm-up scope. The resulting renderer.cfg was byte-identical across the restart.

| Launch | Loading | Settled | Graphics stage | Shader kinds |
| --- | ---: | ---: | ---: | ---: |
| Fresh | 165.740 s | 174.239 s | 167.912 s | 242/242 |
| Restart | 8.797 s | 30.182 s | 25.099 s | 242/242 |

The fresh launch built a 106.9 MiB pipeline cache. The restart matched its stamp and moved the shader pass behind the first view. It still counted 961 pipelines during the background pass. Read both parts of the warm-up line before interpreting the zero before the view. Loading and graphics overlap. The test stopped at the guide without connecting. It measures startup and does not establish a cause for sustained low gameplay FPS.

For a preset comparison, inspect the active texture tiers, cloud mode, terrain texels, tree shadows and cascade count after the change. Earlier rooms can still hold their previously built props. Compare a stationary view after terrain and feature work settle. At a 2560×1440 viewport the 75% Balanced scale requests 1920×1080 with dynamic scaling disabled. To isolate shader and shadow cost from pixel count, restore 100% scale while keeping Balanced.

## Offline preset check

On the development build, a scripted launcher handoff and a stationary offline view in room 1 exercised the in-game preset handler at 2560×1440. Full warmed volumetric clouds, reflective water and the enhanced atmosphere. Switching to Balanced compiled flat clouds in 1.75 s and rebuilt terrain. The draw state switched to flat clouds, two cascades and 1536 terrain texels. Full used four cascades and 2048 texels. Balanced retained ambient occlusion, screen-space reflections and high model textures on both sides of the restart.

With VSync and the frame cap disabled, the last ten-second sample before restart measured 15.51 FPS. After restarting with the same renderer.cfg and camera, a settled sample measured 15.16 FPS. Both reported 330 draw calls. At 75% scale after restart, median work took 3.53 ms, draw took 61.53 ms and GPU time was 21.17 ms. At 100% scale the same view measured 15.01 FPS. GPU clocks varied, the virtual display reported no usable refresh rate and another GPU job overlapped initial startup. These are checks of state transitions and log coverage. They do not predict native display performance. There was no persistent mismatch in the observed preset changes and no large FPS recovery.
