---
id: "FIX.90"
kind: "fix"
status: "done"
priority: "P3"
area: "bugfix"
legacy_id: "FIX.90"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1581-1589"
closed: "2026-10-12"
---

# FIX.90 What a hand cannot say about a climb in the relief block

## Current triage

Concrete climb issue closed by landed grey-mountains bake 2026-10-09; generic hand precedence belongs in contracts, no new fix inferred.

Evidence: ["TODO.md:1581", "CHANGELOG.md:1418 2026-10-09"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1581–1589

- **FIX.90 What a hand cannot say about a climb in the relief block** (F M · U M · I M · C M) *met on the map-editing
  block, 2026-10-08; leads*: (a) data/overlays/relief_scale.json lies over spaces.json (MapOverlay.DEFAULTS), so a
  hand line cannot set a room's `relief_scale`: Foothills of the Grey Mountains (7649) is still drawn at 0.70 for a
  step of 13.8 to the river that the hand's `elevation` -9.2 has made 4.6; (b) a room raised more than half a storey
  over the room at the other end of a long way loses the way's trodden path (PathRules, "same band"): the two hand
  climbs from 7648 to 7646 are 2.0 each for that, where the words want a storey each, and the rest waits for a bake
  (terrain_facts_hand.json orders, as the Redhorn's); (c) the rule that raises rooms of one name with a raised room
  lifted Grey Mountains (7645) with the top (7646): held off by hand (`elevation: null`).
  - **Done** (grey-mountains-bake, landed 2026-10-09): the climb is the land's own (ledges at 3.5).
