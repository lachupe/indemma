---
id: "Y.22"
kind: "feature"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
legacy_id: "Y.22"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5729-5747"
closed: "2026-10-29"
---

# Y.22 The readings' 412 uncertain lines

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5729–5747

- **Y.22 The readings' 412 uncertain lines** (2026-10-09; the list: archive: tasks/place-readings/PUSH-UNCERTAIN.md (git tag docs-archive-2026-10-21) on
  branch `readings`, tag archive/2026-10-09/readings): the lines whose reading would change a room's stone (natural,
  hewn, worked) or sky (open, roofed, underground) but are doubtful. **Decided by the user, 2026-10-09:** "You can use
  it to affect the lightning, visible lightning, but the sun flag for SUNDEATH of trolls always wins". So the sky
  readings may set how a room is lit and looks (light from above, the dark of a roof or of rock), while whether the sun
  reaches a room (a troll's sundeath) follows MUME's own flag (NO_SUNDEATH / SUNDEATH) alone, as the 17 sun-flag
  lines already say.
  - **The stone lines (171 rooms): apply all** (the user, 2026-10-09), the hand entries' and the holds' rooms too; the
    user complains where a wall looks wrong. Not applied yet: tools/place_readings_apply.py on branch `readings`.

  **Applied 2026-10-09** (0e75e22f): 212 lines in 63 places; left out 17 against the sun flag, 28 against the user's
  hand entries and holds, 129 that would take rooms out of their place, 5 stone lines on open rooms. Places to look at:
  archive: tasks/place-readings/CHECK-2026-10-09.md (git tag docs-archive-2026-10-21).
  **2026-10-10 (TODO B.6 P3; archive: tasks/place-readings/APPLY-2026-10-10.md (git tag docs-archive-2026-10-21)):** of the rest, 11 lines applied (7
  room-moving, 4 of Weathertop's held rooms); the other room-moving, hand and held lines stopped (they take rooms out
  of the user's frames or their reading's space: a question); the 17 sun-flag lines skipped for good (the flag
  always wins); the chasm's two skipped.
  **2026-10-10, P3b (the user: "Look-only sky", TODO B.6):** the 105 stopped sky lines of 23 places (Bear Market
  included) applied as `look_sky` lines, the look alone, with 16 of their masonry lines; the sun flag still wins.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
