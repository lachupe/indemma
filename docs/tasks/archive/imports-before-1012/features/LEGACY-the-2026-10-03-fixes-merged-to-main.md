---
id: "LEGACY-the-2026-10-03-fixes-merged-to-main"
kind: "feature"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "LEGACY-the-2026-10-03-fixes-merged-to-main"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2659-2661"
---

# The 2026-10-03 fixes merged to main

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2659–2661

- **The 2026-10-03 fixes merged to main** (FIX.23-26, 28, 29, 31-34, 11.9's note; CHANGELOG), the fast tier 139/139;
  none seen live yet. FIX.26 reads MUME's movement lines in the client as a stopgap (no move_in/move_out markup
  came): MMapper should add it. input_routing_smoke fails four Tab-targeting checks, as before these.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; landed bundle / screen-check note; items re-filed where live
