---
id: "P.16"
kind: "feature"
status: "superseded"
priority: "P2"
area: "performance"
legacy_id: "P.16"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5134-5165"
closed: "2026-10-29"
---

# P.16 Render scale on integrated GPUs

## Current triage

Render scale/floor shader/fast rooms built; default-below100 recommendation explicitly superseded by85e22324 full resolution. Native experiment not ready, shader spills/real-render checks remain.

Evidence: ["TODO.md:5138", "git85e22324 2026-10-11", "src/runtime/render/renderer_choice.gd:192"]

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5134–5165

- **P.16 Render scale on integrated GPUs** (F H · U H · I H · C S) *the perf work handed to the release session,
  2026-10-09 ("Hand performance optimizations work to the Release build thread")*. The frame-cost round on the ThinkPad
  (archive: perf/frame-cost-2026-10-07/RESULTS-2026-10-09.md (git tag docs-archive-2026-10-21), 8d9bf00c): at 1920x1080 on Mobile the frame is fill-bound,
  GPU 30-100 ms a frame over seven rooms; half resolution alone gains 63.2 ms (median), all geometry hidden 71.5. The
  game has no 3D render scale (no `scaling_3d_scale` anywhere). To do: Game > Render scale (100 %, 85, 75, 67, 50;
  bilinear or FSR 1 where the renderer has it), a default below 100 on an integrated GPU, the HUD at full
  resolution; measured with tools/frame_cost_probe.gd. The class rows of that round are within the GPU clock's
  noise under the balanced profile (a clean round needs the performance profile, with the user, or many repeats).
  Also handed over: FEAT.8's follow-ups (frame times with the mobs layer on, a full-map check) and the creature
  bodies (31 Tripo, 16 Meshy players, 40 Meshy mobs coming; 800-5,000 triangles, each its own skeleton, no
  MultiMesh, no LOD).
Built 2026-10-09/10 (perf-p16: Game > Render scale, floor shader 138,576 -> 40,348 instructions, floor-land split 6344d5bf, room build profile, fast rooms f4478146); open parts below; history in docs/history/todo-done-2026-10.md
    no change; maze mist maybe ~3 ms (proposal, needs the clean round). Left: item 2, the ground shader (an agent is
    on it); item 4, a clean round under the performance profile with the user present; the look of FSR at 75 % in a
    real window (the user).
  - **The floor shader split, 2026-10-09 (floor-land, 6344d5bf):** full, land and cliff (40k / 22k / 23k
    instructions). Next, not started (no new TODO picking until the user says): the full (water) variant's 223 spills.
  - **C++ band body and plan workers:** WIP on branch `native-bands` (0ac95a23), paused at 99% usage (user-approved
    experiment, not for landing). Bit-exact on 2,656 bands from 4,200 rooms; about 40x faster than GDScript on one
    worker (500 against 13 bands/s), 833 bands/s on 3 workers. Next: re-measure after the thread-safety fix (1 band in
    611 differed before it), the stress test, the fill-time matrix, the gate. godot#124010
    still open upstream. The user, 2026-10-09: C++ (GDExtension) is acceptable for optimization in the end, despite
    CLAUDE.md's "no addons".
  - **Fast rooms on by default since 2026-10-10** (fast-rooms-default f0503e3b); --no-fast-rooms / MUME3D_FAST_ROOMS=0
    switches it off. Open: the gate was red under load 8-10 on reach_preload_smoke (walk 47-52 % against 55, fast
    rooms on), local_spaces_smoke (268 ms against 250) and instance_cache_smoke (node count 43557 against 43561, steps),
    the last two with fast rooms off; to be read on the verifier's quiet run, instance_cache's count compared on main.
  - **Fast rooms in the user's window (2026-10-10):** "much, much faster"; the land fill had 6 long frames of 260-420
    ms and no freezes, against many of 400-1,000 ms plus 2.7-3.7 s freezes before (a busy machine again: the cache
    shrank on low free memory). "Built the land" wall time is no yardstick (pacing); compare long-frame counts from
    frames.jsonl instead. Candidate for on by default once a plain run on the same route confirms it. Next lever: the
    main thread's own fill work (tail, ground growth, props, nodes).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.136 drafts (PERF.22, PERF.9, PERF.11, PERF.17); P.16 decided 10-11
