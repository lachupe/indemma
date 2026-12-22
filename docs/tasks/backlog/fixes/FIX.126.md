---
id: "FIX.126"
kind: "fix"
status: "done"
priority: "P1"
area: "assets"
legacy_id: "FIX.126"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6056-6057"
closed: "2026-10-13"
---

# FIX.126 props_smoke red on main

## Current triage

Fixed 2026-10-12 (cac69753): MapLayout's RoomDataCache kept a second memo of MapOverlay.resolve() answers, one per room id, and forgot it only on its stamp (the layout's counts of changes, another overlay, MapOverlay.forgotten, Discovery) -- which a direct write to overlay.data moves none of. The four checks that write a room's props, suppress, add or variant and read them back were therefore answered with the derived result. The overlay's own memo (MapOverlay._resolved), which remembers the patches each answer was merged from and merges afresh when the data no longer says them, is now the only memo of resolve(); RoomDataCache keeps relief, boundary, is_indoor and by_cell. Evidence: props_smoke 3097 checks green with adra.xml headless (whole-map checks included), room_data_cache_smoke 17 checks green, quick gate 6/6 against origin/main ff6fe369. Left unverified: no picture depends on this change -- it only moves which memo answers resolve().

Props override/variant behavior red; regression diagnosis required, do not delete assertions.

Evidence: ["TODO.md:6056 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6056–6057

- **FIX.126 props_smoke red on main** (found 2026-10-10 by the models session, on a45b52eb alone): "A room's own props
  replace the derived ones" and "An author's variant overrides the text's" fail. Owner: none yet.
