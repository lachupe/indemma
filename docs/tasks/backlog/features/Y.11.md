---
id: "Y.11"
kind: "feature"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
legacy_id: "Y.11"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5624-5634"
closed: "2026-10-29"
---

# Y.11 Fog per place

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5624–5634

- **Y.11 Fog per place** (3.0; M; medium): mist sheets per place. **Designed 2026-10-04 (Fable adviser,
  archive: readings-proposals/ambience.md (git tag docs-archive-2026-10-21), last section):** not the global weather fog (shader rebuilds, occludes); ground
  sheets along each misty place's outline reusing maze_mist.gd, fainter than the maze, fading at night and under
  weather fog; mist and fog drawn, haze a nudge at most, smoke and steam to Y.12, dust skipped. First step data only
  (readings_mist.json).
Built 2026-10-04 (CHANGELOG): place mist sheets in maze_mist.gd from readings_mist.json, Game > Ground mist on / faint / off; nothing rendered yet; history in docs/history/todo-done-2026-10.md
  Open questions: the look and the default strength (on as designed, or faint) wait for the user's live look or an
  off-screen capture of a misty place in both renderers; a room misty "over the water" with no water room beside it
  on the grid draws nothing; the dawn peak and haze's saturation nudge were left out.
  2026-10-10 (P4, branch readings-p4-mist-ground): the place mist thins near the camera (0.2 within 4 units, whole
  from 16; the maze's mist unchanged). Left: the picture round.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
