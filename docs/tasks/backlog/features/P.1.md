---
id: "P.1"
kind: "feature"
status: "superseded"
priority: "P2"
area: "performance"
legacy_id: "P.1"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4723-4740"
closed: "2026-10-29"
---

# P.1 Batch the built world per 4×4 block (B1)

## Current triage

L0/L1 and L2 already shipped (cf62f072); old waits-for-user text stale. L3+ batching remains; recount imported LODs before expensive redesign.

Evidence: ["TODO.md:4723 (live snapshot 2026-10-12)"]

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4723–4740

- **P.1 Batch the built world per 4×4 block (B1)** (F H · U M · I H · C L):

  | What | Batched as | Draw calls |
  | --- | --- | --- |
  | Walls | one MultiMesh per piece and material | ~2,170 → ~100 |
  | Props | merged per material | Bree 1,548 → 286 |
  | Vegetation | per block | forest 2,538 → 925 |
  | Terrain | one material, per-room data in a texture | 161 → ~20 materials |

  At zoom 150 a view now draws 4,715 (Bree) and 7,955 (forest; 38% more since the variance work).
  Watch faded walls, hidden copies of shared walls, prop holder nodes and block rebuilds. Needs P.2
  first.
  - State 2026-10-02: the design and probe on main (081acde2, docs/batching-design.md); L0 and L1 landed (185d3200: prop meshes 1,328 -> 224, Forward+ draws at zoom 150 3,195 -> 2,117); L2 (small props cast no shadow and fade beyond ~70 m) prepared on worktree-agent-ab1b956495eb4a347, waits for the user's look; L3+ (BlockBatcher) after.
  - **The user, 2026-10-09**, on the GPU side of the perf study (the floor shader made cheaper, small props without
    shadows and faded beyond about 70 m, i.e. this L2, and the P.8 shadow items): "All of this sounds like must
    have." (L2 itself landed on 2026-10-02 as cf62f072, src/runtime/rooms/prop_detail.gd; the "waits for the user's look"
    above is stale.) Left with it: the meshes that still cast at full detail inside the sun's reach, the imported
    ones without LODs (139 of 411 in Bree, 2026-10-02; the Meshy and Tripo models since not counted).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.136 drafts (PERF.22, PERF.9, PERF.11, PERF.17)
