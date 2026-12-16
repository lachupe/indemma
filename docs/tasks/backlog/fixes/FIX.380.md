---
id: "FIX.380"
kind: "fix"
status: "open"
priority: "P1"
area: "layout"
renamed_from: []
owner: "unassigned"
---

# FIX.380 — Down/up exits default to miniatures: make instance the auto default for vertical spaces, miniature only when rooms fit in place at full size
## Goal and scope

The user found many down (and up) exits still lead to miniatures; the project prefers instances. Cause: the auto
default. `Storeys.place_vertical` (tools/found_gd/layout/storeys.gd:537-540) and `LayoutPlacement.place`
(tools/found_gd/layout/layout_placement.gd, the display choice after `SpaceSchema.says_display`) draw a space as a
miniature whenever its fit `best >= settings.miniature_floor` (0.25, tools/found_gd/layout/rule_settings.gd:162, L-13
"a guess to tune"), else a portal; only a hand `display` wins.

Steps:
1. Count the effective auto→miniature spaces map-wide (`display_by` not "hand"): 198 auto entries in
   data/overlays/layout_hand.json and 1120 in data/overlays/found.json to start from; split by up/down vs level,
   and by fit (1.0 = rooms fit in place at full size, below = scaled).
2. Propose and implement: for up/down spaces the auto default is an instance (portal); a miniature only when the
   rooms fit in place at full size (fit 1.0, the "small places drawn in place" rule). One rule in one place for
   both call sites (remove the duplicated choice), with a contract test that an auto vertical space below full
   fit is never a miniature. Hand displays keep winning.
3. List what found refresh the change needs (which found.json spaces change display, whether their fronts/portals
   need rewriting), for the coordinator's single found writer; no found.json write from the worker.

Owned paths: tools/found_gd/layout/storeys.gd, tools/found_gd/layout/layout_placement.gd, tools/found_gd/layout/rule_settings.gd,
a new contract test. Not: found.json, layout_hand.json.

## Acceptance

- The count (before/after) is in this ticket, by kind.
- Auto up/down spaces below full fit are instances; full-fit small places stay drawn in place; hand displays unchanged.
- The found refresh needed is listed; arrows and ways in do not rise (batch tool before/after or space_dump).

## Validation

New contract test; `tools/quick_gate.sh --auto` (layout smokes); on the Arch queue, the arrows/ways-in count before and after.

## Decisions and evidence

Coordinator brief 2026-11-07 (from the user's surprise at down exits into miniatures). Memories: small places
drawn in place; arrows are defects. No code yet.

## Re-scoped 2026-12-16: audit every miniature that fits at full size (P1)

The user, 2026-12-16: "The miniatures and city kit all together seems to provide a lot of issues." Reports (verbatim): "Why is it marked
as a miniature btw? all 3 rooms are full size" (MAPEDIT.1387), "why is this an extra room? It should be in the same space as rooms
north" (MAPEDIT.1427), "remove the miniature, place rooms in the actual bree. They all fit." (FIX.1172, 12-16), "The exits down in
miniatures often do that. Make this small place an instance. Why is it a miniature in the first place?" (MAPEDIT.1456, 102652, 12-16).
Also MAPEDIT.1377, 1397, 1450; FIX.1174 (miniature walls shown outside); FIX.366's verdict.
Added acceptance: the list of every miniature whose rooms are free at full size at their cells, with one verdict per space (kept
miniature, instance, full size) and the rule that decides it in one place; the count by kind before and after.
Analysis: <storage>/ticket-analysis-1216/clusters.md, class E. The Bree kit plan (FEAT.633) keeps miniatures as they are and fixes none
of these (<storage>/ticket-analysis-1216/bree-poc.md section 2).

## Handoff / resume

Updated: 2026-12-16
Branch: fix/380-miniature-rule-1216
Implemented: one rule for the auto display, `LayoutPlacement.auto_display()` (bake/layout_py/layout_placement.py, its GD twin
tools/found_gd/layout/layout_placement.gd), called by `Storeys.place_vertical` and `LayoutPlacement.place` (the old inline
`"miniature" if ... >= miniature_floor` and the small building's `>= inside_floor` are gone and forbidden in facts.json row
`space.auto_display`). Full fit is drawn in place at full size; below full fit a space entered up or down, or laid over more
than one storey, is an instance; a miniature only for a level space of one storey that must squeeze; a squeezed miniature
whose rooms stand free on their own cells beside the front room goes onto them at full size (`place_in_own_cells`); hand
displays, scales and footprints win. ADRs 0023 and 0044 followed; none reversed.
Counts (the bake's layout over the map seed, 1424 spaces; before -> after): auto miniatures up/down squeezed 12 -> 1 (a hand
scale), level over storeys squeezed 20 -> 0, level one storey squeezed 90 -> 90, full fit 376 -> 376 (276 up/down, 100
level); all miniatures 550 -> 519, portals 685 -> 716. 31 spaces change display, all miniature -> portal: 11 up/down,
20 level (13 small buildings, among them 102652 An Elegant Kitchen and 101581 Entering a Damp Chamber).
Audit: 91 level miniatures have their rooms free at full size at their own cells: 84 already full size in place, 6 hand
(kept, candidates for a hand change), 1 refused (blackened-walls: outside its parent miniature). List with a verdict per
space, the change table and the found refresh: <storage>/ticket-analysis-1216/miniature-380.md.
Found refresh: 25 of the 31 are top-level in found.json bake.spaces (display and front portal display to portal), 6 nested;
57 rooms in bake.realised to drop; fronts keep their spot; coordinator's arrow census before/after still owed.
Validation: tests/test_auto_display.py (rows, a laid-map check), tests/auto_display_smoke.gd (GD parity), quick_gate.
Next action: coordinator: found refresh + arrow census in the next baking batch; the user or Fable: open questions below.
Blockers / unverified: (1) ADR 0044 says underground places are instances; 185 down caves and 29 down houses at full fit
stay full-size miniatures under their front room by the full-fit rule; (2) full-fit spaces are still `miniature` records at
scale 1 ("Why is it marked as a miniature btw? all 3 rooms are full size"): making them world rooms is a data-contract
change of its own.
