---
id: "FIX.380"
kind: "fix"
status: "open"
priority: "P2"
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

## Handoff / resume

Updated: 2026-11-07
Commit: none
Implemented: nothing yet
Validation: none
Next action: count the auto→miniature spaces
Blockers / unverified: the 198/1120 counts are the coordinator's, not re-measured
