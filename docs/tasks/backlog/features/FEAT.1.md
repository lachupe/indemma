---
id: "FEAT.1"
kind: "feature"
status: "done"
priority: "P1"
area: "FEAT items (features found behind map requests)"
legacy_id: "FEAT.1"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "887-897"
closed: "2026-10-29"
---

# FEAT.1 A developer room info panel: everything that happened to a room

## Current triage

Room provenance/info panel would help geometry editing; scope a compact current-room history rather than loading project history.

Evidence: ["TODO.md:887 (live snapshot 2026-10-12)"]

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 887–897

- **FEAT.1 A developer room info panel: everything that happened to a room** (F M · U M · I H · C M) *the user,
  2026-10-04, after FIX.65's doubtful word hits*: "I think render it per description. if possible with a tooltip
  stating its origin. Or rather, add a TODO, to add a developer quick info screen for the room, which explains all
  the transformations that happened to this room. Rules applied, hand movements, props and their origin, description
  facts applied and not applied. May be as expandable room info panel, per click on some button in the panel in
  developer mode." Builds on FIX.72 (the room panel names the place a room is drawn in) and the props' provenance
  (memory: every prop keeps why it is there). Sources to show: the space and rule that placed it (found.json, spaces.json
  hand entries, Pandora), moves (base_moved report lines), each readings layer's entry with its evidence (sides,
  side_kinds, props, skies, light/lamps, mist, ground, materials, place, water), FIX.65's named openings, and the reading's
  facts NOT applied (with why). Developer mode only; not a play-mode tooltip (memory: no extra tooltips in play mode).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; checked: room_dossier_smoke and mstale exist
