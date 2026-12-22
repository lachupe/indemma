---
id: "P.10"
kind: "feature"
status: "superseded"
priority: "P2"
area: "performance"
legacy_id: "P.10"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4852-4874"
closed: "2026-10-29"
---

# P.10 Measurements

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4852–4874

- **P.10 Measurements** (F H · U M · I M · C S) *screen for the GPU parts*:
  - The Intel iGPU was measured off screen on 2026-09-30 (`archive: perf/igpu-2026-09-30.md (git tag docs-archive-2026-10-21)`,
    `tools/headless_gpu_run.sh`): Mobile fastest (GPU 14-24 ms median), Forward+ slowest, Compatibility between. The
    user decided: Mobile by itself on an integrated GPU, Forward+ on a discrete one (`docs/renderer-choice.md`).
    Left: an integrated GPU picking Mobile by itself was never seen (no Vulkan driver for the Radeon on the Arch
    box, no cage); the Radeon run there (install RADV, cage, wlr-randr) *user*; Mobile's light limit per mesh (8
    omni, 8 spot) under many lamps; the restart on Windows and macOS; every method has a 30-130 s frame on a cold
    cache on the Intel iGPU, and Compatibility's load there one of 129-332 s even warm (unexplained).
  - The phased 30-second real-window run in Bree (room 117089). It would show whether the frame is
    CPU- or GPU-bound, the cost per draw call on Mesa's Intel driver, and the effect of Mesa's
    glthread and `--render-thread separate` (experimental in 4.7.2; `run.sh` does not pass it). It
    also covers skinning, lamps, rain and snow fill, first shader compiles, VRAM, and shadows at
    zoom 60 and 150.
  - The idle spikes (21-23 ms about every 5 s; 58-69 ms with a crowd or a fight) are unexplained.
  - The "after" numbers predate the stairs, variance, local spaces, raised rooms and exit lines
    (Bree has 28% more nodes). Also unmeasured: a step in a crowded room, the tooltip under a moving
    mouse, and HUD draws.
  - Growth: `MapTerrain._toned` went from 3 to 158 entries over 600 steps, and about one untraced
    object is left per step. The memory of the kept level batches (about 2.4 MB for level 0) and of
    the resolve cache is unmeasured.
  - The background save of `mobs.json` was never run while the importer writes it, and neither save
    was timed inside the running app.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.136 drafts (PERF.22, PERF.9, PERF.11, PERF.17)
