---
id: "FIX.38"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.38"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2780-2787"
closed: "2026-10-12"
---

# FIX.38 Fornost: an empty view where a side has no exit

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2780–2787

- **FIX.38 Fornost: an empty view where a side has no exit** (F H · U H · I M · C M) *the user, live test 2026-10-03,
  screenshot*: in Guild Street (#3896) the side without an exit opens onto bare grassland to the horizon, with a few
  wall blocks standing far off; "there is literally nothing rendered - empty direction". A city street's side
  without an exit should be closed by the city (house fronts, a wall, the street's end), not open land. Read with
  2.1b (Fornost's layout) and the Instance type the room panel shows.
  **Fixed 2026-10-03** (CHANGELOG; pictures in archive: tasks/live-test-2026-10-03/fixes/ (git tag docs-archive-2026-10-21)): in Discovery mode the side
  was left open for an undiscovered miniature's walls (house:mume:14405000), which are never drawn; it is walled now
  until the house is found. Left (2.1b, FIX.41): past the walls Fornost still stands on open grassland.
