---
id: "Y.6"
kind: "feature"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
legacy_id: "Y.6"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5540-5545"
closed: "2026-10-29"
---

# Y.6 Secret doors' looks

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5540–5545

- **Y.6 Secret doors' looks** (4.4; S; low-medium): the readings step docs/outdoor-doors.md plans (its "Files and
  landings" item 5: a hand entry `door_looks` keyed by the edge, and a readings layer whose door field is read before
  the name); the outdoor-doors branch it waited for landed 2026-10-07, so it can start. With the wall kits (2026-10-06, FEAT.3/FEAT.5): a secret door that is a piece
  of the wall (RoomDoors.hang_slab_leaf(), slab_mesh()) is still cut from the dungeon kit's wall, so in a dwarven or
  elven room it turns as a slab of dungeon stone in a wall of the kit's; it wants the kit's wall for its slab when
  this is taken up. Not started.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
