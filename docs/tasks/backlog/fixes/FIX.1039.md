---
id: "FIX.1039"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1039 — A mass in a hole of a place that states its roofs (Rivendell's white tile) gets the plain elven lid: the hole's cluster carries no roof facts
## Goal and scope

A mass standing in a hole (a cell no room holds) beside a house of a place that states its roofs (`elven_roof`, Rivendell's white tile, FEAT.407) is roofed with the plain elven lid, not the place's tile kit.

Found by elven_roof_smoke: `A mass in a hole flanked by ["3", "7"] is elven in tile: elven, ` and the same for `["7"]` (the lid's `elven_look` is empty).

Real fault or stale test: a real fault of the game, from reading; not seen on a picture.

Cause (from the sources): since 200ac41a6e ("Rip out, cut 14: buildings and settlements are baked") `MapRoof.elven_lid_look()` reads the stated roof from the cluster's baked roof facts (`cluster["roof"]["elven_roof"]`, written by `MapBuildings.roof_facts()` for the clusters of rooms). The two places that build a hole's lid (`src/runtime/world/map_window.gd` and `src/runtime/world/local_space_root.gd`, the `"anchor": "hole:..."` clusters) pass `rooms: []`, a `place` from `MapRoof.flank_place()`, and no `roof`. So the lid is elven (the place is read) and its look is none.

Fact and owner: not looked up (filed from a test); the fixing branch names it with `tools/facts.py who`.

## Acceptance

- A hole's lid beside rooms of a place that states its roofs wears that place's roof, by one owner of the roof facts (the bake's record for the hole, or the flanking building's), not a second reading in the game.
- elven_roof_smoke is green.

## Validation

elven_roof_smoke by name (fast tier); the quick gate of the fixing branch. A bake input changes: the landing package bakes.

## Decisions and evidence

- 2026-12-10, branch fix/baked-fixture: elven_roof_smoke was moved onto baked made-up maps and its room clusters carry the bake's roof facts; the two hole checks stay red and show this fault. Nothing in src/ or bake/ was changed for it.

## Handoff / resume

Updated: 2026-12-10 Europe/Riga
Commit: none
Implemented: nothing
Validation: none
Next action: decide the owner of a hole lid's roof facts, then carry them to the two hole clusters
Blockers / unverified: read from the sources; no picture of a hole lid in Rivendell was taken
