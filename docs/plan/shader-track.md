---
status: current
checked: 2026-12-29
---
# Shaders: looks, cost, compiling and old hardware

2027-01-02 · User "Review shaders code for efficiency compatibility performance and well bullshit. Do they make sense??", then "Files 7 tickets, research deeper on all of them. I am very interested in 1, 2, 4 (?? move not finished to bake?)". Read-only review at 3ea7e1d927, nothing run in Godot. Seven tickets, research in each: PERF.330 (land and cave-shell pixels that end hidden run the whole shader; sunk land under floors is overdraw on Mobile), PERF.331 (near land 45 to 105 reads a pixel, table by stage, seven candidates), FIX.2568 (size gate skips on Mesa 26.3.3 and reads 6100; no count of work), FIX.2569 (the painter keeps the old runtime vertex file, 443 lines twice, 149 dead; five bake-only files sit in src/shared; needs a bake), PERF.332 (the measurement P2 asked for), FIX.2570 (six sine hashes, step 5), FIX.2571 (housekeeping). Order proposed: FIX.2568, then PERF.330's count, then PERF.331 part A.

2026-12-29 · PERF.306 fast exit 11d28518f3. On the rented RTX 5070 Ti, room 4951, Mobile ABBA, panel 641/589 to 192/233 ms and opportunities for presentation during save 11/11 to 0/0. Ending draws twice, four whole files, 69.9 MiB accepted on restart with driver disk cache off. Total quit 3337/3936 to 4103/2941 ms. Cache interval 2423/3034 to 3842/2633 ms. No demonstrated acceleration of serialization. Godot 4.7.2 main.cpp:5083 counts offscreen resource flushes too. Compare storage/rented/results/perf-quit-cache-1229-1229-023547-1886261, storage/perf/close-1229 and the laptop's separate prove-225/run-1227-051942/A trace (9.951 s before opening the file, 1.453 s writing). Next isolate driver serialization and major faults on an authorized laptop run. No extra saves in play.

PERF.305 replay pacing rejected and parked after Performance's storage/topics/laptop-1228/abba-1229-0230. Same 460 kinds, 0 misses and first-use DRAW. A1 did less terrain work. Even against A2 alone the B mean made rooms usable 17.246 s later and replay took 0.745 s longer. Keep existing pacing.

2026-12-29 · User “Keep going. While we wait for the laptop tests, investigate why saving the shader cache takes 13 seconds on exit. Can we speed that up without causing freezes during play? Build, test, land.” PERF.306 takes the close while PERF.305 awaits its separate laptop slot. Preserve no saves in play, the cache and the closing panel.


2026-12-29 · User “continue”. PERF.301 Mobile attribution report landed b9af4e796c. PERF.305 tests timing a slow reveal from its confirmed draw. At batch boundaries the previous implementation sampled a later bind wait, with 48.085 s of pauses in the matched 170.138 s laptop replay. Preserve cold coverage, both bind draws, workload limits and stamp safety. Corrected inherited state and sent perf/replay-feedback-1229 8c1f232cc0 vs acb377a72b to Performance for a stamped ABBA, pending quiet laptop slot. No landing without measurement. Also recorded Performance's real 13.2 s exit under PERF.225. Keep saves out of play.


2026-12-28 · User: “Keep going. Investigate those 14 Mobile specialization requests and see how much faster we can make background replay without slowing down terrain loading. Measure it on the laptop. Build, test, land.

What is background replay?
How do you eliminate hidden viewport renders?

This sounds like very important improvement.”

Verified on main 1b3a1ecfb6. PERF.299 on-demand viewport and shared update replay merged at 3f8e16f234. PERF.230 recovery grouping, timing and tour save merged at 19d2aa875a. Both tickets done. Neither rejected experiment merged. Mobile report requested again via b77988486db0.

PERF.301 Mobile attribution handed over as docs/mobile-specializations-1228 b9af4e796c (a0f325bcf475). Keep 448. The extra 14 were neighbours of the plain river. Isolating it eliminates the dry residual but raises wet first use from 412 to 442 and combined specializations from 871 to 885. Do not land perf/replay-depth-1228. Prior PERF.299 queued after Bake.

PERF.230 rejected overlap 6cd430b908. Laptop ABBA mean 140.700 to 152.954 s and later tiles, with competing GPU work in both B runs. Do not land perf/replay-pace-1228.

PERF.230 handed over perf/replay-note-1228 ebfeca0450 to coordinator 728ca15f3e13 after PERF.299. A redundant recovery note had disabled layout grouping. Only group when the note adds no proof. The test tour now supports --save-warmup after its end marker. Six gate tests and 12 Python modules passed. One controlled laptop pair in storage/topics/laptop-1228/replay-1403, review and analysis in storage/perf/replay-pace-1228/{review230.md,result-note.log}. Same five held IDs, 571 to 446 tail draws, zero misses and DRAW, same 1,589 requests. First frame 26.47 to 21.05 s, view 51.79 to 37.53 s, rooms 85.53 to 68.40 s, tile duration 258.88 to 250.43 s. Graphics minus tiles −53.04 to −50.77 s. Settled 311.10 to 288.48 s. Peak 8,351 to 8,109 MB. Worst startup frame 4.54 to 3.21 s but count >100 ms 852 to 881. Replay 143.83 to 138.24 s. The next launch matched the stamp and replayed 449 in 170.14 s (112.81 s between frames, 48.09 s deliberate pause, 2.06 s marker). No general speed claim.

Next compare matching starts against plain main on the same laptop seed before attributing the difference vs older runs. The measured 19 s exit frame on B, 8.3 on A, belongs with PERF.225's existing open save issue. Both wrote 493.8 MiB with a new stamp. The repeat confirmed nothing new. Leave the user's no saves during play decision intact.

2026-12-28 · User: “Keep going. Do we really need to replay all 1726 pipelines if we have zero shader cache misses? See how much of that background replay we can eliminate. And measure cache retention across releases. Build, test, land.

We had 1200 something pipelines, then we apparently reduced all of that a lot, but now its 1726?”

PERF.231 retention report landed on main 57462a6cf2. See docs/perf/cache-retention-2026-12-28.md. Preserve caches. PERF.299 on-demand viewport and grouped update replay at f3fd6bb4b2 sent to coordinator in 8f8fc72e7e34. Independent review, 5/5 Godot and 12 Python modules. Measured 34/211 Mobile and 52/202 Forward+ actual warm viewport renders with the same 448 input IDs. Keep unique draws. Skipping them despite zero shader misses cost 1,583 Mobile and 2,194 Forward+ first-use requests. Separate 14 specialization requests after both uninstrumented Mobile replays from DRAW stalls. PERF.230 still covers full room and tile pacing. See storage/perf/replay-1228/results.md.

2026-12-28 · User: “Keep going. Find out why we lose cache reuse on startup and how much we can save there. And investigate that 13.6% cave rock regression. Build, test, land. Are all the other improvement landed or ready to land?” Then “I am off to sleep, make decisions yourself. Push this topic”.

PERF.294 cave hash sharing and PERF.295 trusted replay transitions at 2c4d3ebbb9. Landed on main in deb2541994. Both tickets closed. Gate 6/6 and 12 Python modules. All three renderer draws passed. Two GPUs matched all active crystal comparisons exactly. Paired GL cave regression reproduced +15.18% across multiple changes. The palette updates had already cut 13.86% from the slower version. New crystal code −1.47% paired, 8/10 faster. Keep the gradient correction, irregular crystal faces and single-pass selector. See storage/perf/cache-cave-1228/results.md.

PERF.230 evidence updated after PERF.263 removed the last inactive land load. Intel Mobile warm_rounds on ed06893ce5 read 487.4 MiB, accepted the stamp and logged zero shader misses. The 448-kind background pass still took 125.9 s, with 1,726 device requests including hits. Pauses took 26.2 s and waits 3.9 s. PERF.295 saves 105–110 intermediate transitions at current groupings. Separate 82-shader Godot Vulkan trials with fixed translations cut median elapsed time from 66.048 to 22.059 s by restoring the pipeline file. This is existing reuse. PERF.231 still needs a controlled comparison across releases.

PERF.298 follows Performance’s PERF.229 trial. User delegated decisions overnight. Adopt the faster pace on hidden Intel Mobile only (ADR 0576). Held pass 388.2 to 214.9 s in one pair with unequal free memory. See storage/topics/laptop-1228/RESULTS.md and storage/perf/cold-mobile-1228. Keep the final barrier. Independent review passed on 6623b22fb0. All seven Godot checks and 12 Python modules passed. Landed on main in deb2541994 and closed.

PERF.288 (2026-12-28) landed in 98484c730e. The 65 static land texture instructions remain. Fully covered far terrain now takes 3 samples instead of 10, or 4 with the atlas. Mobile GPU comparisons 86/86 within 0.000002608. Godot draws passed on all three renderers. Twelve Forward+ views were within repeat noise. Compatibility pictures stalled on both revisions. Gate 2/2 and 6 Python modules. Intel 5806 of 6000. Palette 166db69165 also reached main.

Terrain compiler CPU showed no reliable gain. Paired changes on RTX 3060 Ti Vulkan were +0.54% for four terrain variants and -3.38% for two palette variants. An isolated saved pipeline hit 18/18 times in new processes, land 307.85 to 1.02 ms. See storage/perf/land-reads-1227/results.md for scope and driver comparisons. Next measure actual startup misses and replay cost. Isolate the older cave top compile regression on NVIDIA GL (+13.6% paired) before attributing it to a particular change.

PERF.281 and PERF.279 (2026-12-27) handed to the coordinator in c7b1b12ece72 at 166db69165 with PERF.276 included. Palette shares exposure and hashes four noise corners at once. Converted optimized palette fragment 5754 to 3152 operations. GPU 216 exact comparisons. Vulkan Mobile and Forward+ gave 24/24 active controls for the final 31, no extra requests, 514 to 393 replay draws and 562 to 438 on the unfiltered checkout set. Compatibility unchanged. GPU draws passed all three, gate 7/7 plus 12 modules. Evidence and next candidates in storage/perf/palette-noise-1227/results.md and size.md. Offered PERF.183 walls and PERF.203 rock floor to Performance. Earlier PERF.272 and PERF.273 branches landed with da3e28cd31.

PERF.276 (2026-12-27) at de06721789. Retained-first on Arch Vulkan Mobile and Forward+ gave 393 positive controls and zero new requests for 121 previous candidates and 3 new overlays. Share 90 old draws and 3 new ones on a stamp match. Keep 31 without matching inputs. Compatibility retained all 517. Gate 6/6 and 12 Python modules. Next investigate repeated cover reads in the palette family. Evidence in storage/perf/replay-keys-1227/results.md.

PERF.273 at 66a4f41df4 sent in b42a28c88cd4 after 6/6 gate and 34/34 exact comparisons. Cave selector −73.8%, road results vary with slope. Of 514 distinct cases 121 were quiet including 50 hover and ice cases on Mobile. Keep coverage pending a reduced-first challenge on the target renderers. Evidence in storage/perf/soil-rock-1227/results.md. Performance owns cold-wait trial 7b0d3c1448, off by default.

PERF.272 (2026-12-27) keeps every selected case and hides trusted offscreen samples after the restored draw. Rented gate 7/7 uncached plus 23 Python modules. The coordinator acknowledged 94ef1b29649d for perf/replay-draw-1227 @ 03856c0dde including sky-reuse. Await nb3, integration store verification and landing. Performance owns the freeze and laptop pair 73460477fd to 03856c0dde when authorized (split agreed in 50532e473a84). Review frame_soil next. Source ranking and limits in storage/perf/replay-draw-1227/results.md.


The one track for every shader in the game: what it draws, what it costs, how it compiles, and whether old machines can
run it. Widened 2026-12-21 from the warm-up track, whose rules and history stay below. The user, 2026-12-21: "Create new
track shaders, write down a plan. Advice with fable." Findings by number (W1, F13 ...) are in the
[review](shader-review-1221.md). Start with `tools/status.py brief --topic="Shaders track"`, then the first open step.
Loading models and rooms is a separate track ([loading](loading-track.md), ADR 0404); house looks stay with the
[House kit track](house-kit-track.md).

Where things stand and what comes next: [handover of 2026-12-22](shader-handover-1222.md).

## Restart reuse and sky on 2026-12-27

User · “Keep going. Let Performance handle the freeze. I am still curious why we need to compile shaders every time. Can we cache more of it? And look for other expensive shaders we can simplify. Build, test, land.”

The coordinator has official landing request 6bebfc013c36 for perf/sky-reuse-1227 @ 73460477fd. The gate passed 7 of 7 and 23 Python modules. No world bake is needed. Verify inclusion on main after the world package clears. Evidence is in storage/perf/sky-reuse-1227/results.md.

- PERF.263 defers binding the inactive terrain material. The old pair requested it even with the other lighting selected, proven with separate empty Mobile caches.
- PERF.262 reads each source once within a check, from 564 reads to 137. All 76 keys and the aggregate match. The existing replay and invalidation rules stand.
- PERF.187 computes two scattering samples when the sun moves and skips invisible stars. Clear daytime sky GPU time dropped 18% on integrated graphics and 17% on the discrete GPU. Of 5,242,880 paired pixels, 44 moved by a single 8-bit step.
- FIX.2050 joins simulated saves before test teardown. The older code aborted after its final assertion. The isolated and shared reruns both exited cleanly.
- Performance owns the freeze. Its laptop priority trial cut the draw wait to 6 ms from 9,612 ms in one comparison. This result is independent of the shader changes.

## Near terrain on 2026-12-27

[PERF.261](../tasks/backlog/perf/PERF.261.md) simplified near terrain in 71c06ae5b6. The isolated desktop pass took 11.7–12.1% less time with unchanged 8-bit colour and wetness in 49,545,216 comparisons. Intel Mobile fell to 5,724 instructions. Compile time barely moved. The renderer tests exposed a distant tree compile error on Compatibility, fixed in 007c987758. All three renderers passed. Both changes landed in 049c22b380 with 17/17 checks. Measurements and limits are in storage/perf/near-terrain-1227/results.md. Performance owns the separate laptop freeze comparison.

## Topic acceptance
- Preserve the approved land appearance across renderers, including roads, wet areas and rock faces.
- Measure equivalent inputs, preserve the 6000 instruction ceiling and keep startup rules unchanged.

## Review on 2026-12-27

User: “Go ahead. Have Claude finish the shader coverage gaps while you coordinate with Performance on the laptop tests.

I am very curious about - why shader take so long to compile every time.
And if there are any purely programmatical improvements possible. 
Again, data structures, used math functions. simple stuff like that even.
And plain - do we need it this complex, can we do it some other way.

Review our shaders” and “When some big findings happen - don't hesitate, build, land”.

Continue the cache proof and producer coverage. In parallel check repeat work, data structures, arithmetic and simpler ways to render the same picture. Build and submit significant verified fixes as they emerge. [FIX.1996](../tasks/backlog/fixes/FIX.1996.md) covers the elevation-dependent terrain loops. Keep decisions 0539, 0553 and 0561 in force.

**Landed on 2026-12-27 at c7a5ea6b09.** The combined gate passed 21/21 for the cache changes, narrower includes, producer coverage, terrain bounds and opt-in frame trace. On the final 479-row catalogue the grass dependency reaches 2 rows instead of 132. The held-time comparison is still due. The catalogue smoke passed 237 checks with a pre-existing dummy renderer error at piece.free(). Next isolate the first draw wait and complete the remaining material proof. The laptop results below precede the combined release.

The laptop Mobile run at 50ca7aceb0 held 7 of 514 cases after a spirit shader edit and reached the view marker in 58.2 s from warm-up start. The no-stamp run took 262.6 s with an existing disk cache. A matching stamp still left a 20.3 s frame before replay. Prioritize first-view readiness separately from the save and restart checks. Evidence on Arch is in `storage/perf/shader-resume-1227/review.md`.

- The coverage and terrain tip f0662dc94a passed its landing gate. Prove the 11 material-only observations against real assignments before removing guessed layouts.
- [PERF.254, narrow include dependencies](../tasks/backlog/perf/PERF.254.md) passed its gate at 5df8fd081f. Pair it with the cache release after the laptop checks. On the 475-row catalogue, a grass include edit reaches 2 rows instead of 131. Measure the held count on device.
- Keep terrain loops dynamic. The corrected bounds fit 5,757 Intel instructions. Replacing a cubic power saved none. Investigate shorter-lived intermediates in nearby ground blending before changing the picture.

The repeat laptop tests at 50ca7aceb0 passed. During play the game wrote nothing, then saved once on quit. The next start read the 585.6 MiB cache. Quitting with an unchanged cache skipped the write. Shutdown took 43.8 s with a save and 9.6 s without one. Performance owns the combined release at 574ffc95aa including the later quit hook. The timing run predates that hook.

The first-view trace joined all 11 frames. The frame following the view marker lasted 16.711 s. Game work took 7.089 s, drawing and the interval just after it took 9.621 s including 9.612 s blocked. Four surface requests and one specialization request came during the draw. Identify the waiting thread's dependency before moving work. The probe completed, then the runner killed a hung shutdown. The diagnostic branch at 8d18ed3e0d passed 73 trace checks and its gate.

Two offline walks found five of the eleven materials attached only on declared layouts. Three were retained without an observed attachment and three went unseen. The probe can miss short swaps. Keep the fallbacks, trace the remaining producers and verify actual renderer keys before pruning.

## Priority one on 2026-12-26 · Compiling during play

The user asked to put on-the-fly shader compilation first and align with Performance. This comes before further shader cost and appearance work. Keep the floor and land measurements in their own tickets. The next check is whether a first visit can draw immediately on both a cold start and a repeat start. Keep the existing look, launcher choice and connection rules (0477, 0478, 0536, 0539).

1. Performance owns the cache write change, incremental invalidation and measurements. Compare the same route with and without writes in play, holding the initial cache, settings, driver and memory pressure constant. Measure bytes, save count, lock duration, pipeline waits, frame times, swap and restart reuse. Preserve a verified save before forced exit. Test interrupted saves and failed writes. A raised threshold alone loses work.
2. [PERF.224, complete surface recipes](../tasks/backlog/perf/PERF.224.md) owns the catalogue gap. Make the same producers supply representative surfaces and runtime geometry. Detect undeclared combinations even when another layout uses the same material. Use walks to find mistakes. Never age a reachable recipe out because a tour missed it.
3. Validate readiness separately from persistence. A matching stamp predicts reuse. Measure actual first-view pipelines in the current process before relying on it. Split first view, loading tail, playable movement and settings changes in the report. Compare first-view preparation with the current warm path before changing the player wait. Any change to the stamp exception in 0539 needs a decision.

### Implementation order · 2026-12-26

User · “Ok, go ahead. Write down exact implementation details. Spread the tickets amongst claude sessions. You control, they implement”. Codex owns integration, acceptance and review scheduling. Claude implements one ticket per branch. The Performance lead controls its existing cache workers and supplies the laptop measurement. The branches below use b39b2e307a as the reference for source lines. Work can proceed concurrently only on distinct paths. Refresh against the preceding landed change before merging a shared path.

**1. Keep saves out of play and keep update work proportional to the change.** Two existing Performance assignments, PERF.225 (cache persistence) and PERF.226 (incremental stamps). FIX.1830 (verified cache repair) goes first. Hold the original cache tip 1b47d51833 and its dependent 98b08a34dd until the four review objections are resolved.

- In shader_warmup.gd:514–545,1827–1854 and pipeline_cache_seal.gd own one save policy. Apply 64 MB during held work, checkpoint before releasing the world, suppress growth-triggered saves through visible replay and play. startup_watch.gd:423 must never restore 0.25 MB in play. Keep project.godot, quit_exit.gd:82–92 and the existing facts and documentation with that owner. A warm view may precede settlement.
- Baseline growth evidence at the last successful checkpoint. Separate possible dirtiness from proof of growth. Count no synthetic trigger as user work. At quit coalesce pending work and verify the resulting file before forced exit. A threshold change alone causes no save. If a previous save is busy Godot can skip the request. Unconfirmed persistence cannot mint a trusted stamp. Check no work, cache hits only, actual growth, busy write, damaged header, failure and next-launch acceptance.
- PERF.226 follows on the corrected branch. Check engine, device, renderer, driver, view, settings and cache validity before any per-kind reuse. Index by stable recipe and hash the transitive source dependencies, generated material options and relevant settings. Reject unreadable or ambiguous inputs. One edited include invalidates every consumer, no unrelated consumer. Check add, delete, rename, old stamp, mode switch and cold fallback. Keep the warm_kinds schema stable. Update 0478 with the agreed incremental rule before landing. Never promise that a disk entry is a live object.
- Measure full-file writes from view through quit and matched restart, then held kinds and seconds after one edit. Target zero ordinary-play rewrites, at most one quit save, no lost acknowledged save. Prior observation was four 467–476 MB rewrites in about 20 s. No promised frame-time saving until measured. No additional decision for the existing scope.

**2. Identify the first visible freeze before moving any work.** Two independent Claude sessions, [PERF.227, offline trace](../tasks/backlog/perf/PERF.227.md) and [PERF.228, first-frame timing](../tasks/backlog/perf/PERF.228.md). Performance's four Mobile runs, board 95b681834b07, put the first view at 27–33 s. A 15.44 s frame included 8.18 s draw, 2.00 s tiles, 1.90 s cover and 1.71 s side fill. The sampled 9.07 s futex overlaps those numbers. Eighteen surface requests occurred across neighbouring frames. Cause still unknown.

- PERF.227 owns tools/perf_tour_shaders.py and tests/test_perf_tour_shaders.py. Read the shared parser from perf_tour.py. This avoids the confirmed PERF.115 file conflict. Split each raw log at view_shown, tail and START. Reconcile all five request types, report unknowns and reject incomplete proof. Keep existing tour failures. PERF.228 owns only a bounded diagnostic and test, in tools/first_view_probe.gd and tools/lib/first_view_trace.gd. Extend the existing tour without touching the runtime or the claimed tour script. Join draw boundaries, previous-frame budget, fill and request deltas by measured frame. No synchronous readback. Avoid frame_budget.gd, startup_watch.gd and the PERF.222 tile changes.
- If attribution remains ambiguous, use a separate diagnostic build from the exact 4.7.2 tag. Record monotonic timestamps, caller, shader identity and complete per-shader key at pipeline_hash_map_rd.h:109–152, completion and first use at :179–204. Time actual outstanding waits at :174, distinguish completed fast paths in worker_thread_pool.cpp:403–462, loader and teardown. Separately time device lock acquisition, copy/hash and write at rendering_device.cpp:8661–8676. Buffer per thread and flush outside the frame. Never ship this instrumentation. Stock counters alone cannot prove zero wait. No privileged probe.
- Choose one change from the measured critical path. For a general-pipeline wait prepare only the involved producer/target before use. For upload or tile contention split the responsible producer's work at its measured boundary. Keep ring zero ready, compare worst first frame, time to usable view, peak memory and requests on identical starts. No change to a player-visible hold without a decision. Measurement itself has no promised speedup.

**3. Remove repeated cold waits without releasing cold work early.** PERF.159 covers the Mobile error regression. [PERF.229, cold waits](../tasks/backlog/perf/PERF.229.md) follows PERF.226 and the first-frame trace. One measurement and one implementation session. On one update 293 of 380.7 s were counted as quiet and 33 s as marker time. These are upper bounds for investigation. In shader_warmup.gd:1525–1560 classify each wait by target and mode. compile_wait.gd:87–109,147 and worker_clock.gd:58–97 use different rules for cold and trusted work. Cold resets the 1.5 s quiet interval on repeated rounds and can observe unrelated workers.

- Group only independent submissions within the measured memory budget. Keep dependency barriers before binding, required first draw, heavy groups and final release. Replace repeated quiet checks only where readiness of the exact required general pipelines can be demonstrated. A pool marker, a fixed delay or a zero counter is insufficient. Preserve timeout, interrupted start, GL plain pass, land rounds and the no-early-open tests. Do not copy the warm shortcut into cold work.
- Compare cold and single-include updates, total and per-barrier wait, first playable frame, errors and later misses. Reject any new blocking wait, renderer error, memory regression or hidden early release. Changing 0478's cold barrier rule needs its decision recorded with evidence.

**4. Shorten cached replay without slowing rooms.** [PERF.230, cached replay](../tasks/backlog/perf/PERF.230.md) uses one Claude session after batches 1–3 on shader_warmup.gd:1567–1604,1689–1708,1877–1905. On four stamp matches, graphics lasted 273–328 s while tiles ran concurrently. Quiet was only 0.4–7.6 s. Of 96–101 batches, 90–99 were at minimum size. Pauses accounted for 74–102 s. Graphics ended 7–29 s after tiles. The unaccounted interval needs measurement. No promise of minutes off startup.

- First partition elapsed time exclusively into pumping, binding, showing, markers, deliberate pause and waiting for the next eligible frame. Record tile load concurrently. Trace must leave overlap policy identical to production. Test whether whole-frame cost from unrelated work suppresses batch size. Only on trusted replay, budget by measured warm work and remaining frame headroom. Keep backpressure under load and prioritise first-use general keys. No skipping the tail or suppressing stale-stamp checks. A/B the same cache and room sequence, compare time to ring zero, visible stutters, graphics end minus tile end, total startup and peak memory. Reject an earlier finish bought by later rooms. Keep 0539 unchanged.

**5. Guarantee producer coverage and reduce needless variants.** [PERF.224, complete surface recipes](../tasks/backlog/perf/PERF.224.md), PERF.202 (named label and sprite looks) then PERF.204 (canvas and particle materials). One Claude session per owner plus a follow-up for wildcard removal. Census work proceeds beside 1–2. Serialize shared facts, warm-up and generated file edits after PERF.226.

- First compare every concrete material, layout, primitive and deformation tuple to owner output before adding walk evidence. In tools/warm_kinds_census.gd:443 split material-only observations from drawable layouts. Use MouthFrame.dark's own panel builder in warm_drawn. Test a missing second layout both with and without a walk. Regenerate through tools/warm_kinds.sh after both reviews. Review every row difference. Never hand-edit the generated list.
- Trace each format-zero material to the production binding or prove it is never drawn. Require a producer for replacements and direct server draws. Replace the three-layout guess in shader_warmup.gd:706–728 only after the actual uses are covered. PERF.202 centralizes label/sprite flags in named looks shared with the warm stage. PERF.204 does the same for canvas and particle keys. Verify all makers against facts.json and test first draws on each renderer. Keep the same picture. Remove duplicate submissions only for equivalent resolved state, never by material name alone.
- Measure unexplained kinds, distinct general keys, startup seconds, cache growth and peak memory. Retain the zero-compilation goal and name every remaining specialization. Do not prewarm the outdoor light-state product. Performance estimates 114 s and 150 MB per state and still incomplete coverage. A change to lighting or appearance requires a decision.

**Cache growth experiment after 1 and 5.** [PERF.231, retained cache cost](../tasks/backlog/perf/PERF.231.md) uses one measurement session, no player-cache deletion. Compare isolated inherited and empty application caches on identical driver, settings, map and route with controlled driver-cache state. Record size, restart acceptance, misses, memory, copy time and replay cost over two launches. Vulkan's opaque payload offers no supported per-entry deletion. Godot 4.7.2 rendering_device_driver_vulkan.cpp:5269–5364 loads the whole compatible payload without pruning. Growth from 180 to 476 MB alone cannot identify stale bytes. Only propose reversible generation rotation if the controlled gain pays for rebuilding and temporary disk use. No automatic purge or player-visible rebuild without a decision.

**Control.** Each worker sends a branch and SHA with focused evidence to the lead. One independent review and a second fresh higher-effort read before Godot. Serialize approved runs on the test machine through slots, then one landing gate per final tip and coordinator handover. Never close on a request count alone. Existing results and raw logs stay in task storage.

## Topic acceptance

- No unowned surface recipes, blocking pipeline waits or full pipeline-cache rewrites in play. Report all background requests separately and keep the zero-compilation goal below. A missing trace cannot pass.

- No shader compiles in play: every shader file the game can draw is held, houses included, and a new folder of shaders
  cannot be missed.
- A start waits for compiling, not for fixed pauses.
- Each renderer compiles only what it can draw, OpenGL included.
- The GLSL standard is kept: no undefined operation, no hash that differs by graphics card. The gate checks it.
- Floors take at most half of today's GPU time on the integrated laptop chip (FIX.575); the same pictures unless a step says otherwise.
- Edges, water and window bars hold still while the camera moves.
- Unchanged: at most 16 textures a shader (ADR 0293), every drawn kind before entry (ADR 0419), no main-thread pause.
- Forbidden: raising a ratchet, a second noise or hash beside the shared one, a look change without the user's look.

## The plan

One step at a time. Sizes are worker sessions, guesses. No ticket is filed yet for a step marked "new".

| # | Step | What the player gets | Findings | Proof | Size | Bake, look | Ticket |
|---|---|---|---|---|---|---|---|
| 1 | Hold every drawn shader; each renderer warms only what it can draw | no freeze on first sight of Bree's houses; OpenGL starts without compiling the land bake | W1, W4, W7 | census: 0 unheld files over all of src/; a Bree walk logs 0 "drawn but not held"; the OpenGL start log names no bake, lit land or SSR shader | 3 | none | PERF.126, PERF.18, PERF.176, FIX.996 |
| 1+ | Land detail when the view opens | the land shows its ground texture at once, not a flat blur for minutes | FIX.1415 | the land bake's log times before and after; one laptop batch | 1-2 | look | FIX.1415 |
| 2 | Smooth edges: anti-aliasing row and debanding | calmer roofs, fences, leaves; no bands in the night sky | V1, V2 | pictures and GPU time per choice, on the desktop and the laptop | 1 | look | FEAT.706, under FEAT.624 |
| 3 | One quiet wait in a pass, not one a batch | first start shorter by most of a minute or more | W2, PERF.159 | cold and unstamped-warm logs: quiet under 5 s in all, 0 pipelines at a draw in the Bree tour, 0 engine errors; five clean cold starts on the integrated laptop | 2-3 | none | new, beside FEAT.422 |
| 4 | Measure the long frame of a warm start | tells whether 3.4-6.3 s are rooms or shaders | W3 | one warm start with the room timers and the pipeline counters for that frame; hand rooms to the loading track | 1 | none | PERF.18 |
| 5 | No undefined GLSL, and a gate that counts | river banks, dwarven floors and house walls the same on every card | F1, F4, F5, F9, H2, S5, L2, F27 (S1 retired with the volumetric clouds: ADR 0527, FEAT.723) | shader rules test (pow of a difference, sine hash, reversed smoothstep); counts of varyings, discards and instance uniforms beside the texture count; pictures on Vulkan and OpenGL | 2 | check what enters the land bake | new |
| 6 | Cheaper floors without a new variant | more frames on laptops in towns, caves and open land | F14, F17, F13, F12, F16, F15, F18, F22 | FIX.575's four views before and after each change; compile time of the floor shader | 3-4 | look only for F16, F18 | FIX.575 |
| 7 | Cheaper walls and models, one surface rule | more frames in Bree; rain wets rocks, steps and trees as it wets walls | H1, H3, P1, P3 | GPU time in Bree on both machines; the count of pieces with instance uniforms; pictures in rain | 2-3 | look | new, with the House kit track |
| 8 | Looks | window bars and far sea stop shimmering, polished halls and marble shine, street stones stop popping | H4, S3, F28, F29, F2, F6; S4 last | half-pixel difference pictures; the user's look at each | 2-3 | look | FEAT.624 |
| 9 | Old cards by name, fewer pipelines | 2 GB cards start on settings that fit | W6, W5; F23, F19 only if step 6 misses its target | adapter table test; pipelines a start before and after | 2 | none | FEAT.573, FIX.575 |

First step: **1**. It is a bug players meet now, small, and it puts later variants under the same check.

Step 1 in three hand-overs (plan: `<storage>/topics/shaders-1221/step1-plan.md`, after a Fable adviser's attack):
PERF.126, the held set from the tree, a gate that fails, the house owners declared, faded stage pieces (W7), OpenGL warms
only what it draws; PERF.18, a counter of pipelines asked in play and a guard that keeps an unforeseen piece off the screen
while it compiles; PERF.176, contracts that go red on a new base material outside MaterialLibrary and on a global pipeline
feature switched outside its owner. Limit stated plainly: a new shader's own compile waits on the render thread in Godot
4.7.2 whatever the game does (material_storage.cpp:2423-2440), so only the static rules stop it. FIX.1415 (2026-12-22,
from the Shader session) follows step 1: it touches the same land bake kinds and shares step 3's quiet rule.

After these, if wanted: F3 (streets of unlike stone meet on a ruled line; count the rooms first), F7 and F25 (the land
bake's mixed ground and border; both need a bake), F20 (ground round houses uses the water shader), L1 (cave roof).

Left out on the adviser's word: a model shader without discard (doubles its pipelines, gain unmeasured), P5 and F11
(no known failure), temporal anti-aliasing (no motion vectors, screen-door fades would smear).

## Why step 3 keeps the batches

Binding every shader first and showing them at the end is the pattern under which the Intel laptop hung on 2026-10-02.
So batches are still bound and shown one after another; a finished marker opens the next one, and the quiet proof is asked
once, after the last batch and the model stage. `WorkerClock.through()` stays for proven warm starts only. Off Linux there
is no proof that compiling has ended, only a wait of up to 5 s; an exact proof (a task on every worker at once) is an idea to try later.

## The user's decisions, 2026-12-21

- Start a session on the missing shaders ("how to fix this once and for all. How to make sure this NEVER happens?"), old
  hardware and wasted work. "The rest as you suggest": step 1 first, the track last in the goal order.
- Step 2 (anti-aliasing) goes to the graphics and rendering review session.
- "Make sure shader code does what it has, is ultra lean, optimized and at the same time optimal for compilation."
- Step 1's check must fail, not warn: today `tests/warm_kinds_smoke.gd` only warns of an unheld file, and it looks through the same
  folder list that misses the houses.

## The user's decisions, 2026-12-22

- "make sure you eradicate silly, stupid, unnecessary and slow things out of our shaders." Each shader is judged twice: "slow, minimal
  settings laptops and normal big desktops. May be we need two versions of shaders, if needed." Two versions come from one source by a define, the
  preset picks one, and only that one is compiled at start.
- "And then put them all together to be warmed up and precompiled properly!" The last step holds, warms and bakes every version; a release
  that misses one of our drawn shaders fails its check.
- "Lets disable and retire volumentric clouds for now." They are removed with their setting; the flat sky stays.
- Rock floor: its 55 noises a pixel become a precomputed texture, after a before and after picture.
- House walls (new since 2026-12-19): the solution is agreed with the House kit session.
- FIX.1415 (the land's late detail) is worked as a performance fix. The 144 s first read as the land's compile time was a wait on a swapping laptop.
- Measured by the shader code audit (<storage>/topics/shader-audit-1222/): the land bake, both floors and both sampled lands are the bad
  ones. Dead code in them goes first, because no picture can change.

## The user's go of 2026-12-22 (relayed by the session "Shader")

Verbatim: "Are volumetric clouds even working? I didn't like the way they looked. Lets disable and retire volumentric clouds for
now." / "55 noise calculations per pixel. Mmmm, may this be simplified or pre-calculated somehow?" / "If needed run highest effort
levels, if needed ultracode - make sure you eradicate silly, stupid, unnecessary and slow things out of our shaders. Make sure to
analyse them from two perspectives - slow, minimal settings laptops and normal big desktops. May be we need two versions of shaders,
if needed. And then put them all together to be warmed up and precompiled properly!"

| Job | Ticket | Picture change | Order |
|---|---|---|---|
| Code that can never run out of the ground shaders (land bake snapping, terrain_land branches, terrain's 67 stone copies) | PERF.179 | none | after FIX.1415's code round |
| Retire volumetric clouds | FEAT.723 (closes FEAT.378) | none for the flat sky | from PERF.126's tip |
| Release bakes our shaders, not 305 unused standard materials; the release check fails on a missing one | FIX.1418 | none | from PERF.126's tip |
| Rock floor from a precomputed layer | PERF.181 | 5615, the user's look | after PERF.179's floor part |
| House walls, with the House kit | PERF.183 | the House kit's views | after PERF.179, on the House kit's parts branch |
| Lean and full versions where numbers earn them | PERF.182 | lean looks shown | with the audit's laptop numbers |

Measuring: the session "Shader code audit" (<storage>/topics/shader-audit-1222/) and its scripts. One laptop batch for everything
ready at the time.

## Waiting for the user

1. The anti-aliasing default per renderer, by pictures in step 2. Proposal: SMAA on Forward+, FXAA on Mobile, none on
   Minimum and OpenGL.
2. Whether a cut-away wall or crown should also lose its shadow (P6), by a picture in step 7.
3. FIX.1415: whether the land's own compile joins the start before the view opens (it reverses ADR 0478 item 6 and
   lengthens a cold first start), asked with the numbers of the reading.

## Numbers on 2026-12-20 and 21

| Measure | Value |
|---|---|
| Cold pass, Forward+, test machine | 1220 pipelines, 247 kinds, 190-201 s in the usual runs (292 s the slowest); fixed quiet waits about half of it |
| Warm caches, no stamp | 62.7 s, of it 48.2 s quiet over 27 markers |
| Proven warm start | nothing held; one frame of 3.4-6.3 s; 20-62 s of background pipelines (107 s once) |
| House shaders held | 0 of 5 files; seen "drawn but not held" on three vertex formats |
| House wall pixel | 18 texture reads at any distance |
| Plain grass floor pixel | about 13 noises, 9 of them unused |

# Warm-up: rules and history

What follows is the warm-up track as written 2026-12-17. Its decisions stand; its ticket states are of that day.

## Warm-up acceptance

- A warm-cache start compiles no pipeline in play: the long-frame log counts 0 pipelines and 0 kinds drawn but not
  held after the start (PERF.18).
- The held set (`data/render/warm_kinds.json`) is generated from what the game can draw (ADR 0271): every spatial
  shader file is held on the formats it is drawn on, and walk kinds no walk has seen for a while leave it.
- Nothing from earlier play feeds the warm-up: no start reads or writes `user://warm_kinds.json`; a kind drawn but not
  held is a log line and a count, never a per-machine patch.
- The warm-up's scope follows the user's words: the Minimum preset warms the minimal set and keeps it; arch-class
  machines compile the full pack (PERF.132, ADR 0410). A Graphics change that swaps shaders compiles them before they
  show, the old look kept meanwhile; a row's off choices are not compiled at start (PERF.133, ADR 0420).
- Unchanged: no main-thread pause from the warm-up; a start proven warm by its stamp does not hold the world (ADR 0242).
- Forbidden: a recorded golden list of kinds copied by hand; a test that passes by raising a ratchet's ceiling.

## The user's words

- 2026-12-16 (PERF.132): "We nee to find out which shaders are in use and pre-compile all of them. Considering
  possible live graphics change this becomes even more challenging." Scopes: "If its minimal setting startup - do just
  minimal, and keep it this way. If its something like arch our around that - compile the full pack."
- 2026-12-17, the Minimum preset: "Warm the minimal set" (ADR 0410).
- 2026-12-17: "Is there a way to see, if we are still compiling shaders someitmes?" (open, see Ideas).
- 2026-12-17: "Is there a way to speed up shader phase the second time we load the games? It still takes a while
  chdkcing compiled shaders." (open, see Ideas).
- 2026-12-17, Mobile baking: "Bake the Mobile renderer too ... Put it for sure" (PERF.135, ADR 0413).
- 2026-12-17, the Mac: "Why no mac? Can we do it on github?", then after the first run: "Ok, park it. May be I will
  get someone else with a better mac to run this for me. Not now." (PERF.136, parked).
- 2026-12-17, after the land variants waited 35 s behind the tail LET ME IN let run: "Disable the LET ME IN button, just hide it." (ADR 0429)
- 2026-12-17, this track: "Start with that track. Document the track, please. I might want to hand it over to other
  agent later." (PERF.18 with PERF.133 first.)

## Decisions in force

| ADR | What it holds |
|---|---|
| [0242](../adr/archive/0242-a-start-proven-warm-by-its-stamp-does-not-hold-the-world-for-the-shade.md) | a start proven warm by its stamp does not hold the world for the warm-up |
| [0243](../adr/archive/0243-a-first-start-waits-for-the-shipped-kinds-and-its-first-view-kinds-fro.md) | a first start waits for the shipped kinds and its first view's kinds |
| [0269](../adr/archive/0269-releases-bake-forward-shaders-on-vulkan-windows-pinned-to-vulkan.md) | releases bake Forward+ shaders on Vulkan; Windows pinned to Vulkan |
| [0271](../adr/0271-the-held-set-is-generated-from-the-game-s-catalogues-a-kind-drawn-but.md) | the held set is generated from the catalogues; item 3 (stop the per-machine record) done by PERF.126 |
| [0410](../adr/archive/0410-the-minimum-preset-warms-the-minimal-shader-set.md) | the Minimum preset warms the minimal set (warm-up never off by preset) |
| [0419](../adr/archive/0419-every-drawn-shader-kind-compiles-before-the-player-enters-let-me-in-le.md) | every drawn kind compiles before entry, Minimum too; LET ME IN lets the player in early (revises 0243 in part) |
| [0429](../adr/archive/0429-the-let-me-in-button-is-hidden-every-start-waits-for-its-warm-up.md) | the LET ME IN button is hidden; every start waits for its warm-up (the user: "Disable the LET ME IN button, just hide it.") |
| [0420](../adr/archive/0420-a-graphics-row-s-choice-is-a-feature-the-chosen-one-compiles-at-start.md) | a Graphics row's choice is a feature: the chosen one compiles at start, another on Apply behind the old look (revises 0419 in part) |
| 0413 (with PERF.135) | releases bake the Mobile renderer's shaders too |

Facts and owners: `start.held_kinds` (src/runtime/render/shader_warmup.gd:pick), `render.warm_features`
(src/runtime/render/feature_groups.gd:FeatureGroups), `render.shader_files` (no `Shader.new()` under src/),
`release.baked_shaders` (tools/release/packer.py:with_baked, with PERF.135).

## How it works today (2026-12-17)

- **Kinds**: a kind is a material on a vertex format. `data/render/warm_kinds.json` (written by `tools/warm_kinds.sh`)
  ships 122 kinds (69 materials, 19 formats); a start warms about 176 and creates 530-780 pipelines.
- **Scopes** (PERF.132): minimum / laptop / full, per machine and preset; FeatureWarm compiles the engine features in
  use (normal-roughness, SDFGI and the rest) in the background, again after Apply; every drawn kind whose feature is on
  compiles before entry (ADR 0419: a cold Minimum start 235 kinds, 2 left out); LET ME IN lets the player in early and
  the rest compile in the background.
- **CompileWait** is the one owner of "compiled"; FrameBudget scope `render.feature_warm` paces FeatureWarm.
- **Baking** (ADR 0269, 0413): release exports run the shader baker for Forward+ and Mobile on Vulkan; 610 scene
  shaders each. The baker sees only materials saved as resources; the ones code builds at run time (LandBake,
  TuftShader and their twins) are never baked.

## Numbers to beat

| Measure | Value | Source |
|---|---|---|
| Cold full-map load, Forward+, arch | laptop scope 57 s warm-up, worst frame in play 0.15 s; full 28 s / 0.12 s; minimum 29 s / 0.11 s | PERF.132 "Decisions and load test (2026-12-17)" |
| Second start | 12.7 s against 62.6 s cold; about 12 s of it "quiet" waits, not compiles; still marked cold | loading session's runs, PERF.132 |
| What baking saves | cold warm-up 72.2 s plain against 64.5 s baked (about 11 %); the rest is the driver's own compile | PERF.39 (2026-12-06) |
| Baking on later starts | kit.load 1.2 s to 0.06 s; worst walking frame 958 ms to 175 ms | PERF.39 |
| Baked coverage on a walk | 88 scene shaders compiled without baking; 54 still with baking, all built by code | PERF.39 |

## Tickets, in order

| # | Ticket | What | State 2026-12-17 |
|---|---|---|---|
| 1 | PERF.18 (P1) | shader compiles in play: close the warm-up's gaps; acceptance: the warm-cache tour compiles no pipeline after the start | slice 2026-12-16 landed (every shader a file, generated held set); the rest is PERF.126 plus the proof tour |
| 2 | PERF.126 | hold the 17 unheld shader files on the formats their owners draw (owners declare needs), expire walk kinds, stop the per-machine record (ADR 0271 item 3); the ShaderMaker / CompileWait / ResourceMemo re-derive is a follow-up (ticket Handoff) | parts 1 and 2 on branches, in review; part 2 compiles every drawn kind before entry, no tail split (ADR 0419) |
| 3 | PERF.133 | the Graphics rows that swap shaders (water, clouds, atmosphere, land) compile the chosen choice at start and another on Apply behind the old look; land detail stays on LandBake's own warm | on a branch, in review (ADR 0420) |
| 4 | FIX.1183 | shader_warmup_smoke clock_through flake (gate red, intermittent) | open |
| 5 | FEAT.422 | first start: progress instead of a black screen; measure the second start | open; the second-start idea below fits here |
| 6 | FIX.869 | dead tangent leftovers, including the warm-up's carriers | open |
| 7 | PERF.39 | the baker trial: its record still says "do not land"; baking went live with ADR 0269 | close on records with its numbers |
| - | PERF.132 / PERF.135 | features by scope, LET ME IN / Mobile baking | landed or queued; verification |
| - | FIX.996 (P0), FEAT.556 | Intel Mac Radeon start crash; Minimum preset | wait for the tester's Mac |
| - | PERF.136 | Metal-baked shaders from a Mac CI step | parked by the user; branch `perf/macos-shaders-1217` |
| - | FEAT.154, PERF.19 | variant defines advice; what a packed release changes | later |

## Ideas not yet tickets (ask the user before filing)

- **A visible "still compiling" signal**: a line in the frame-time display while pipelines compile, and the long-frame
  log's late count fixed to count compiles after the start. Proposed 2026-12-17, not decided.
- **Faster second start**: the 12 s are mostly quiet waits on kinds the first start left to the tail; warm those in
  the first session's background so the second start is proven warm (ADR 0242). Not decided.

## How to measure

- Cold or warm full-map load per preset on the test machine: `tools/perf_tour.gd` through `tools/headless_gpu_run.sh`
  under `tools/godot_slot.sh`, with a fresh data and cache folder per run (`INDEMMA_TOUR_DATA`), `--preset=NAME`,
  `--legs=east_of_bree`, `--method=forward_plus` or `mobile`; keep the cache folder for the warm run. Wait for no
  package and 10 GB free memory first; one capture-class Godot at a time.
- Traps: `perf_quick.sh --room` crashes in StartupWatch.finish_load (no landmarks; also on main); perf_tour forces a
  cascades row, so the full preset reads as custom and gets the laptop scope.
- Warm-up state per run: the `warm_scope` lines in the data folder's logs; compiles in play: the long-frame log.

### The same picture with a branch (the lead, 2026-12-22, the user asleep)

Measured on PERF.185's GPU kit (weak chip): a branch that skips work where its weight is 0 leaves the skipped pixels
exact, but changes the GPU compiler's rounding where the work is still done (up to 11 ulp in room water; 1.2e-4 where a
noise amplifies it). The phi between a result and its readers changes which inexact folds the compiler makes. So for
every "same picture" step with a branch:
- Gate only the expensive calls (noises, hashes); keep the arithmetic as on main, in one place, computed once.
- The GPU kit shows the skipped pixels bit-exact (the sign of zero only in NORMAL, where the skip makes it) and every
  control seen. Pixels where the work is still done are reported by size, not hidden and not called "the same".
- The in-game views decide: main twice first (the capture noise), then main against the branch; a view where nothing is
  computed differently shows max 0.
- The threshold for the other views is the session "Shader"'s call, 2026-12-22, reversible, made so that rounding
  nobody can see does not wait for the user (the user is told in the morning). Its words: "At most 1 step of 255 in
  any channel, scattered, no shape in the mask: the same picture. It lands, and the ticket states the count and the
  largest step." "More than 1 step anywhere, or a mask that shows a shape, an edge or a flicker between frames: it
  does not land as \"same\". First look for the cause (an amplifying noise, half precision). If it stays, a fresh
  reviewer who does not know which picture is which says whether a person can see it. Visible or unsure goes to the
  user." The kit's half-precision counts (PERF.191's rapids) go by the same rule: give the largest step, not only the
  count. "This is no looser test for changed looks: a changed look on purpose still always waits for him."

## Mac baking (parked)

Run 50046177000 on GitHub's macos-15: Metal works ("Apple Paravirtual device (Apple5)"), the Forward+ export took
73 min and failed some variants with "'sampler' attribute parameter is out of bounds: must be between 0 and 15";
Mobile cancelled after 30 min. To resume on a real Mac: `tools/release/macapp/bake_shaders.sh OUT.pck` with
`GODOT_BIN` set, on branch `perf/macos-shaders-1217`; check the sampler errors and whether the Mac reads the pack.
