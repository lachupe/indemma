---
id: "G.12"
kind: "feature"
status: "superseded"
priority: "P2"
area: "Gameplay needs from the logs"
legacy_id: "G.12"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4670-4675"
---

# G.12 The mount

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4670–4675

- **G.12 The mount** (F M · U L · I M · C M), with 6.1's riding lines. Show where the mount is,
  whether it follows, and its moves (`Mount:Weak`). Warn before a no-ride room ("Oops! You cannot
  go there riding!" 237 lines) and give one key to dismount, lead and ride again after.
  **The warning built 2026-10-04** (CHANGELOG): riding (Char.Vitals' `ride`), a step typed into a room the map marks
  NOT_RIDABLE says "<room> cannot be ridden into" with G.10's other cautions. Left: where the mount is, its moves,
  and the one key to dismount, lead and ride again.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
