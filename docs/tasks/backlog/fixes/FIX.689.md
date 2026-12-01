---
id: "FIX.689"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.689 — Miniature buildings beside house fronts stand on a pale green 'built' city-ground plate (14379, 98914)
## Goal and scope

Seen in the laptop's verdict of package s1128g's 12 house pads (main 87ffdbec9; pictures storage/ticket-shots/s1128g-hand/,
table rooms.json): at 14379 and 98914, next to the house, a second small building stands on a pale green square plate. It is not
a second drawer of the same house (checked by the house-faults detector on fix/house-pads-front-room): it is a different building
drawn as a miniature on a square plate of kind `built`, painted as city ground:
- near 14379: Village_Timber at rooms 78443-79965;
- near 98914: Barn at 98919.
That plate is FIX.668's look for miniatures, which ADR 0146 rules out for houses (a house is a model outside on a flat pad, its
ground the land's own).

Scope: find every miniature building drawn on a `built` plate on open land, map-wide (a detector, AGENTS.md principle 1), and
draw its ground as the land around it (flat pad with eased edges, ADR 0146) or the plate the culture's words name, not city
ground. Read FIX.668 first: it is open and its acceptance broke on 2026-11-28; this may be the same class.

## Acceptance

- No miniature on open land stands on a city-ground plate unless its words name paving.
- 14379 and 98914 show the building on the land's own ground.

## Validation

Detector count before and after (dry, on the baked world); quick_gate; one package bake; pictures of 14379 and 98914.

## Decisions and evidence

- ADR 0146 (houses on flat pads); FIX.668 (the plate). Found 2026-11-28 by the house-pads worker (Orga reshape session).

## Handoff / resume

Updated: 2026-11-28
Commit: this record
Implemented: nothing (ticket)
Validation: none
Next action: the coordinator places it (cellar-gaps worker or block B6)
Blockers / unverified: whether FIX.668 and this are one class
