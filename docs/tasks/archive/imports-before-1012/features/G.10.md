---
id: "G.10"
kind: "feature"
status: "superseded"
priority: "P2"
area: "Gameplay needs from the logs"
legacy_id: "G.10"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4661-4668"
---

# G.10 Water, falls and exhaustion ahead

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4661–4668

- **G.10 Water, falls and exhaustion ahead** (F M · U L · I M · C S). Before a step into deep water,
  a CLIMB or a FALL, say what it needs (swim, moves) and warn at low moves or hit points. Deep
  water was retried six times in a row in `some.fights.mov`, and `Silicon_redhorn.txt` ran out of
  moves and died.
  **Built 2026-10-04** (CHANGELOG): a step typed ahead (G.6's walk) says what it asks: "Step 1, east: a climb;
  Anduin is deep water (swim); only 5 moves left." (the exit's CLIMB, FALL, DAMAGE, GUARDED; the room's WATER, RAPIDS,
  UNDERWATER; the moves or, for a fall or a hurting way, the hit points under a quarter), with G.9's sun in the same
  line. Left: the movement keys, and what a climb or swim costs in moves (MUME does not say; a table would).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
