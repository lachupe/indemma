---
id: "G.1"
kind: "feature"
status: "superseded"
priority: "P2"
area: "Gameplay needs from the logs"
legacy_id: "G.1"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4599-4605"
---

# G.1 Which map the player has

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4599–4605

- **G.1 Which map the player has** (F H · U M · I H · C S) *user*. MMapper's bundled `arda.xml` has
  no hidden doors (`adra.xml` has 2,646), 433 named door exits against 1,714, 23 deathtrap rooms
  against 70, and no Moria (1,227 rooms in `adra.xml`). Of the 92 door names typed in the logs,
  it has 27 and `adra.xml` 73. Door keys, discovery mode and Moria all depend on the richer map.
  Tell the player on load when the map lacks hidden doors, and say where a fuller one comes from.
  - **Open questions:** can a user get a map like `adra.xml`, or does the client have to learn one
    in play (G.2)?

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
