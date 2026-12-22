---
id: "PERF.153"
kind: "perf"
status: "superseded"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
closed: "2026-12-19"
---

# PERF.153 — Main thread on performance cores: on hybrid CPUs pin the main thread to the P cores at start
## Goal and scope

Request: the user, 2026-12-17: "Do we have something like "main core"? ... does godot pick the core affinity properly on a system with E-cores and P-cores?"
Outcome: on a hybrid CPU (cpu_core and cpu_atom lists both present, Linux) the game moves its main thread onto the P cores at start; worker threads stay free. Off hybrid CPUs or off Linux nothing changes.
Depends on: PERF.152 (core logging, the proof).
Constraints: no comments in code; a performance switch in PerformanceSwitches (FEAT.664) if one fits, default on once measured.

Fact and owner: new: main_thread.cores -> src/runtime/core/main_core.gd:MainCore

## Acceptance

- On Linux with /sys/devices/cpu_core/cpus and /sys/devices/cpu_atom/cpus both listed, the world's start moves only the main thread (its id from /proc/thread-self/stat) onto the cpu_core list with `taskset -p -c`; the game's log has one line `main core: main thread N pinned to P cores ...`.
- Off Linux, without both lists, or with `INDEMMA_MAIN_CORE=0` / user argument `--no-main-core`, nothing is pinned and the line says why (`main core: not pinned, ...`). No performance config exists on main (PerformanceSwitches, FEAT.664, not landed), so the override is the env/argument pair.
- The P/E lists are parsed by CoreMeter (PERF.152) alone.

## Validation

- tests/main_core_smoke.gd (fast): the decision on fixture lists and files (hybrid pins cpu_core; one kind, a missing or broken list, off Linux or the switch pin nothing), the thread id from a stat line, the taskset arguments, and on a non-hybrid machine the start pins nothing.
- tests/core_meter_smoke.gd: the shared parser is unchanged.
- Live follow-up on the hybrid laptop: the start line names P cores, `grep Cpus_allowed_list /proc/<pid>/task/*/status` shows the main thread on P cores and the WorkerThreadPool threads on all; frame p50/step and startup models against the 2026-12-18 core test.

## Decisions and evidence

Laptop core test 2026-12-18 (main 65f370d5d1, report arch:<storage>/perf/core-test-2026-12-18/REPORT-2026-12-18.md):
no affinity, the main thread sat on P cores 45 % / E cores 55 % of 308 samples across 12 cores. With the whole game under `taskset -c 0-3`: filling frame p50 43.5 -> 36.0 ms (-17 %), step 93.9 -> 73.8 ms (-21 %), work p90 74 -> 44 ms, startup models 16.4 -> 12.0 s. Both runs CPU-bound (work 26-36 ms, gpu 13-16 ms).
Proposal (coordinator session): pin only the main thread (its TID from /proc/thread-self), e.g. `taskset -p -c <P list> <tid>` once at start, so workers keep the E cores.

## Handoff / resume

Updated: 2026-12-18 (Europe; fixer)
Commit: see branch perf/main-thread-pcores-1218
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: MainCore (src/runtime/core/main_core.gd) decides from CoreMeter's lists and pins the main thread with one taskset call at MapExplorer._ready (after the game log is attached); fact row main_thread.cores.
Validation: main_core_smoke 16 checks passed on the edit machine (no hybrid CPU: "not pinned, no hybrid CPU"); core_meter_smoke passed.
Gate: quick_gate --landing on 03ce594696 FAILED only in tests/test_fact_owners.py (2 failures; the new fact row main_thread.cores is listed among those it flags).
Next action: fix the main_thread.cores row so test_fact_owners passes, rerun the gate; then the laptop run per Validation's live follow-up, then decide default-on as a PerformanceSwitches entry once FEAT.664 lands.
Blockers / unverified: real pinning untested (no hybrid CPU here). Threads the game itself starts after the pin (IoQueue, LinkThread, frame log writer, MainThreadWaits, Workers.thread) inherit the P-only mask under Linux; the engine WorkerThreadPool, render and audio threads start before scripts and keep every core. Needs taskset (util-linux) on PATH; without it the line says so.

### 2026-12-18 laptop run with the pin (branch @ 4fd80bbcb1, laptop session)

First runs said "main core: not pinned, no hybrid CPU": CoreMeter.read_text used get_as_text(), which reads nothing from
/sys and /proc; fixed with KernelText (4fd80bbcb1). Then: `main core: main thread 1559309 pinned to P cores 0,1,2,3`;
Cpus_allowed_list: main thread 0-3, the 14 WorkerThreads, disk, swapchain and async-io threads 0-13, two `_watch`
threads 0-3 (started after the pin). Main thread on P in 402 of 402 samples; busy workers P 537 / E 674.
Frames (13:38:23-13:39:07 UTC, 341): frame p50 62.7, work p50 42.7, gpu p50 34.0; step p50 114. NOT comparable with the
morning's run B (frame p50 33.4, gpu 13.3): that run's start room was underground ("the start room is underground"), this
one outdoors (the land drawn), a fresh worktree (cold shader cache, one 49 s draw stall, PERF.18) and a newer main.
Next: two back-to-back runs in the same worktree, same start room and walk, pinned and INDEMMA_MAIN_CORE=0.
Evidence: <storage>/perf/pcores-1218/ (runF-cores.txt, run5-stdout.log).

### 2026-12-18 the afternoon laptop runs were slower: cause still open (laptop session)

Withdrawn: an earlier note here blamed the battery. The user: "i unplugged only when tests finished"; the AC state and
the 800 MHz iGPU clock were read after the unplug, and upower's history is written in batches. All afternoon runs were
on the charger, balanced profile, same walk as the morning's. Known: the first afternoon run's slow loading was the cold
shader cache (fresh worktree); with a warm cache loading matched the morning (rooms 4.0 s, models 12.6 s, graphics
9.3 s, settled 28.7 s against 3.7 / 12.0 / 8.6 / 28.3). Not explained: in play the GPU median 34-51 ms against the
morning's 13.3 ms. Differences left: the build (main 65f370d5d1 -> 1d87574a6b + PERF.153: PERF.126, PERF.133, PERF.148,
FIX.963, FIX.793, FEAT.453 caves among 36 runtime commits) and the native core library (loaded now, missing in the
morning). Pin evidence stands (main thread on P in 307 of 307 samples).

### 2026-12-18 pinned vs unpinned on the laptop: the pin triples the GPU time (do not land default-on)

Same build (4fd80bbcb1), same worktree with a warm shader cache, same walk, on the charger, balanced profile; only
INDEMMA_MAIN_CORE=0 differs. Pinned (13:45-13:46 UTC): frame p50 72.2, gpu p50 51.5, rest p50 81.8 ms; main thread on P
100 %. Unpinned (13:50-13:51 UTC): frame p50 38.8, gpu p50 12.5, rest p50 33.4 ms; main thread E 72 % / P 28 %. The
morning's test pinned the whole game with taskset -c 0-3 (frame p50 33.4, gpu 13.3). Reading: on this 15 W chip the
CPU cores and the iGPU share one power budget; a main thread pinned to a P core with the worker pool on all 14 cores
takes the budget from the GPU, whose clock drops. The pin as built is harmful here. Single runs each (n 332 / 506), so
confirm with one more pair before deciding, and measure the GPU clock during the run (gt_act_freq_mhz).
Options: drop the ticket; or pin to P only together with the worker pool kept off the P cores, or the whole game as in
the morning test; any default only after a measured pair. Withdrawn: the hand-over of 4fd80bbcb1 (gate passed, not sent).
Evidence: <storage>/perf/pcores-1218/run6-stdout.log, run8-stdout.log, runG-cores.txt, runI-cores.txt.

Confirmation run, pinned again (13:52-13:53 UTC, the user's request, same walk): frame p50 53.7, gpu p50 37.4, rest
p50 33.3 ms; main thread P 99 %. Charger online in all 137 samples (not the power supply). iGPU actual clock
(gt_act_freq_mhz, every 0.5 s): median 600 MHz of 2100, at 2000+ in 5 % of samples, while GPU-bound. Missing: the clock
of an unpinned run, to close the power-budget reading. Evidence: run9-stdout.log, runJ-cores.txt, runJ-power.txt.

### 2026-12-18 off-screen laptop tours (perf_tour --mode=gpu --preset=laptop --method=mobile --legs=east_of_bree)

Charger on, balanced profile, one run each; <storage>/perf/pcores-1218/tours/ (tours.log, *.out, *-clock.txt).
- today (4fd80bbcb1) unpinned, 2nd run: median 25.5, p90 56, gpu 18.0, stay 38 fps, load 66 s, swap 0.
- today, main thread pinned: median 31.8, p90 75, gpu 24.2, stay 29 fps (load 319 s, swap 4.4 GB).
- today, whole game on P (GODOT_SLOT_CPUS=0-3): median 48.9, p90 157, gpu 28.4, stay 17 fps.
- morning build (65f370d5d1, world-ea0bf8c1, no native core) plain: median 33.0, p90 53, gpu 25.1, stay 32 fps.
- morning build, whole game on P: median 46.1, p90 73, gpu 21.6, stay 23 fps.
- iGPU actual clock median 400-650 MHz of 2100 in every run.
Reading: today's build is not slower than the morning's; pinning the main thread is worse than not pinning; the whole
game on P is worst in both builds (the morning core test's gain did not repeat off screen). The common limit is the iGPU
clock on the balanced profile (memory: the game is smooth only on the performance profile). Next: the same tours on the
performance profile (a system setting: the user's yes first). Decision: PERF.153 not landed; drop or rethink.

The user, 2026-12-18: "No, it crashes. We will have to measure everything without the performance profile." All
laptop measurements stay on the balanced profile; the iGPU clock limit there is part of the target, not a setting to
change.

### Closed 2026-12-19: not landed (laptop session)

Pinning the main thread to the P cores slowed the user's laptop (the user, 2026-12-18: "it feels like pinned one runs
slower"; pinned GPU median 51.5 / 37.4 ms against 12.5 unpinned, the iGPU at 600 MHz pinned; the off-screen tours the
same way). On this 15 W chip the CPU and iGPU share one power budget. Branch perf/main-thread-pcores-1218 is kept,
never landed. The kernel-file reader it found (KernelText) landed on its own (PERF.152, aaf712d5f4). Any new try at
core placement starts as a new ticket with a measured pair on the balanced profile.
