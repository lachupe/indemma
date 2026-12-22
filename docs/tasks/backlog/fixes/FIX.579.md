---
id: "FIX.579"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.579 — Measure: specialization pipeline churn while walking and GPU-fence waits inside room work
Area: render / streaming (diagnosis)
Depends on: none

## Goal and scope

Two things measured but not explained:
1. With the warm-up on and warm caches, walking Bree compiled 449 pipelines (PLACE pipelines=+449, new_kinds=0:
   every material kind was in the warm-up's lists); in the long frames 455 specialization and 4 surface. The views
   compiled ~140 surface + 200-300 specialization after the load, also with the camera still. Likely the Mobile
   renderer's per-object keys (light counts, multimesh flags); they compile on workers behind the ubershader, so the
   cost is likely CPU power (PL1) and dearer pixels, not stalls. Not proven.
2. The process step waits on the GPU fence (drm_syncobj) inside room work: 27 frames >50 ms in the user's run
   (room.build 13, room.sides 8), 15 in the walk (spaces 7), with almost no GPU read backs left (1 in the walk). An
   upload/staging-buffer flush is a guess.

Measure both and file the fix: log the specialization key bits per compile and the time per compile; take an off-CPU
stack of a fence wait inside room.build/spaces; major page faults per frame (10 GB swap in use on the laptop).

## Acceptance

- A short note naming what makes the specialization pipelines and what the fence waits inside the work are, with the
  fix ticket(s) filed.

## Validation

Laptop off-screen runs (long_frames_probe, INDEMMA_FRAME_DETAIL=1); perf/off-CPU sampling.

## Decisions and evidence

Evidence: sibling `storage/perf/laptop-7fps-2026-11-20.md` (raw runs in `storage/perf/laptop-7fps-2026-11-20/`), "Q1" and "Q3". Advised by Fable, 2026-11-20: measure before saying what to change.

First round (2026-11-20 18:10, the user allowed perf): `perf record -e context-switches -c 3 --call-graph dwarf` over an
off-screen Bree walk (raw: storage/perf/laptop-7fps-2026-11-20/perf-cs.data, main-cs.txt). The main thread's switches
(counts, not time): 83.5 % preempted while running, file reads (fread/read on the main thread) 6.0 %, the GPU fence
(drmSyncobjWait inside libvulkan_intel) 4.1 %, mutex 3.1 %, condition waits 2.2 %. The Godot frames above the
fence wait are unnamed: the 4.7.2 release binary is stripped. To name who waits, the next round needs a Godot 4.7.2
build with symbols (scons debug_symbols=yes, same version) or Mesa's dbgsym, and an off-CPU time profile (sched
tracepoints need perf_event_paranoid -1). RenderDoc 1.47 (in ~/.local/opt, the user's yes): its Python hooks never
start under Xvfb here, so per-draw GPU timing needs an interactive capture on the user's screen.

## Handoff / resume

Updated: 2026-11-20 CET
Commit: none (filed from the laptop 7 fps investigation, branch perf/laptop-7fps)
Implemented: nothing
Validation: none yet
Next action: add the specialization key logging and take an off-CPU stack in one laptop walk
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: ca9d60987e FIX.1009 warm stamp waits for pipeline cache; PERF.24/52 pipeline work
