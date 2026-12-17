---
id: "G.14"
kind: "feature"
status: "superseded"
priority: "P2"
area: "Gameplay needs from the logs"
legacy_id: "G.14"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4679-4685"
---

# G.14 Portals, death and loot

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4679–4685

- **G.14 Portals, death and loot** (F M · U L · I L · C M each):
  - a key book of portal and `watch room` keys by place;
  - after a death, mark the corpse's room and the way back from the Halls of Mandos or the prayer
    city; **built 2026-10-04 as text** (CHANGELOG): the room panel says "Your corpse: <room>, 12 steps: 3e n 2w ..."
    after each position (CorpseRoute, the shortest walk over the rooms entered), and "Your corpse is here." at it.
    Left: a mark on the map and in the world;
  - a corpse panel with one-key get, and the carry limit from `MMapper.Char.Burden` (10.4).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
