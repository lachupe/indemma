---
id: "G.5"
kind: "feature"
status: "superseded"
priority: "P2"
area: "Gameplay needs from the logs"
legacy_id: "G.5"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4631-4636"
---

# G.5 Deadly places the map does not flag

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4631–4636

- **G.5 Deadly places the map does not flag** (F H · U L · I M · C S) *user*. The Chamber of
  Rainbows, which the logs call a deathtrap, has no DEATHTRAP flag, and the fall from the stone
  bridge at Mahal's Wells has no FALL exit. Add hand entries in the shipped overlay layer, or ask
  for MMapper map edits. In `adra.xml` the Chamber of Rainbows is a plain Moria cavern with four
  exits, so the room that kills may be a neighbour: check which one before flagging *live*.
  - **Open questions:** mume3d's own list, or flags in the map?

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
