---
id: "P.12"
kind: "feature"
status: "superseded"
priority: "P2"
area: "performance"
legacy_id: "P.12"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4894-4915"
closed: "2026-10-29"
---

# P.12 The instance cache

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4894–4915

- **P.12 The instance cache** (F H · U H · I H · C L) *user asked, 2026-10-01; owner: followups (archived 2026-10-02)*: "If you were in
  them, they are cached. Sometimes you flee in/out/in/out. This must NOT take ages." Measured, designed and built
  Built 2026-10-01/02 (`docs/instance-cache-design.md`; `MemoryBudget`, FrameCache eviction, long frames); history in docs/history/todo-done-2026-10.md.
  thrown away while they compiled, fixed in `MaterialLibrary` (twins kept, `keep()`, `keep_under()`, `pin()`). Left:
  1. The surround (step 9's rest): its key still holds the Discovery policy's revision, so with the mode on a room
     found anywhere makes the next entry gather again (19-31 ms); its built bodies are made again from the mesh on
     every entry.
  2. `DiscoveryController.discovery_neighbours()` misses rooms in the frame drawn (a room beside a room found, with
     the higher id, keeps its old side and props: the design's "Found on the way"); `MapWindow.discovery_beside()`
     is the rule a kept frame uses. One line to swap, about one more room built in the frame a room is first entered.
  3. A side's band of growth differs between two builds of one room (`RoomBands`; found by the digest, left out of it).
  4. The budget measured: thousands of rooms hidden in the tree were never tried (a few hundred were), nor whether
     an integrated GPU wants a lower share than the 50 % it now gets like any machine, nor how much of what an
     eviction frees the allocator gives back to the system (the resident size did not fall when 286 rooms went).
  5. First entries: the spaces are left to the frames now (2 at most in a step, 24-65 ms before); the surround is
     still gathered in the step's frame (`step.surround` in frames.jsonl, 19-45 ms), and the frame of renderer time
     after a crossing is as measured before (open question 1).
  6. A session: doors open as a frame is hidden, lids under a live crowd, a real window, the Intel GPUs.
  7. First sight with a cold shader cache held the frame it was drawn in (`draw` in frames.jsonl: 0.4-0.9 s
     entering a town on the RTX card, 134 s at the start on the ThinkPad): P.14, built 2026-10-02.
  - **Done 2026-10-02**: core and window landed (389f316e and after); the room buffer at most 8 GB (run.sh `--room-budget-gb`).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.136 drafts (PERF.22, PERF.9, PERF.11, PERF.17)
