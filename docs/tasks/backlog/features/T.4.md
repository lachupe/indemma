---
id: "T.4"
kind: "feature"
status: "done"
priority: "P2"
area: "tests/tooling"
legacy_id: "T.4"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5872-5875"
closed: "2026-10-12"
---

# T.4 Leaking tests

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5872–5875

- **T.4 Leaking tests**: `trade_windows_smoke` no longer leaks past the default allowance (the app's own 112 objects
  were a menu lambda holding its MenuRegistry, fixed 2026-10-01, a66e6b6). Still listed in `tests/leaks.txt`:
  first_person_smoke 1,730, hooks_smoke 1,360, unit_frame_smoke 140, key_hints_smoke 140: the map's class_name
  cycles reached through Hud -> Minimap (Combat looks' finding, 2026-10-01), to fall as the model/view knots break.
