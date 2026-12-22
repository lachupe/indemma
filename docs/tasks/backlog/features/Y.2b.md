---
id: "Y.2b"
kind: "feature"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
legacy_id: "Y.2b"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5507-5514"
closed: "2026-10-29"
---

# Y.2b The band renderer's straight runs

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5507–5514

- **Y.2b The band renderer's straight runs** (from Y.2's captures, 2026-10-03): long hedge and rock bands run straight
  along cell edges at overview distance (RoomBands.build_band()); older than the readings, but it breaks "nothing
  natural on a straight line". Owner: whoever holds room_bands.gd (Architecture).
  **DONE on branch worktree-agent-a1e11940f15315e1e (2026-10-04), for landing; unseen** (nothing rendered): a natural
Built 2026-10-04 (branch worktree-agent-a1e11940f15315e1e, RoomBands.band_line(): natural bands follow a wandering line; tests/band_line_smoke.gd), for landing, unseen; history in docs/history/todo-done-2026-10.md
  - Open questions: is the swing enough from the overview camera (b3-overview:116654), or too much (bands now reach
    4.8 into a room)? Should a band between two rooms of different ground follow the ground's own blend line
    (terrain.gdshader's ground_warp(), shader-only today) instead?

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
