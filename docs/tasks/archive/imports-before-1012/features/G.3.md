---
id: "G.3"
kind: "feature"
status: "superseded"
priority: "P2"
area: "Gameplay needs from the logs"
legacy_id: "G.3"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4611-4617"
---

# G.3 Door alerts

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4611–4617

- **G.3 Door alerts** (F H · U M · I H · C S), next to 11.2. "is opened from the other side" (919
  lines in 75 files) goes by in the fight text. Show it on the door's frame and as a short alert,
  and add a close-if-open key that reads the door's state instead of sending blind (3,745 "It's
  already closed!" lines). An automatic re-close waits for G.13.
  The alert built 2026-10-04 (MMapper fd51f9c2 on night-door-by); history in docs/history/todo-done-2026-10.md.
  per change. Left: the close-if-open key (the door row's Close already dims at a shut door, and its key still sends
  blind: a "close only if open" variant), and the door's frame in the world.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
