---
id: "G.6"
kind: "feature"
status: "superseded"
priority: "P2"
area: "Gameplay needs from the logs"
legacy_id: "G.6"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4637-4645"
---

# G.6 Guard typed-ahead moves

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4637–4645

- **G.6 Guard typed-ahead moves** (F M · U M · I H · C M), MMapper plus the client. Check each
  queued move against the map's exits and the doors' known state before it is sent, and say which
  step would fail ("Alas, you cannot go that way..." 2,392 lines in 112 files). Drop a queued
  `kill` or `cast` once the room changes, and say where the target went ("They aren't here." 4,319
  lines; about 18 times in `cuba.txt` alone).
  The warning built 2026-10-04 (typed-ahead steps walked on the map); history in docs/history/todo-done-2026-10.md.
  (Discovery mode). Left: the doors' known state on the way (only the body's room's doors are known), the movement
  keys (only typed lines are walked), and the queued `kill`/`cast`: once MUME has the line the client cannot drop it,
  so that half needs MMapper's queue or is not possible.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
