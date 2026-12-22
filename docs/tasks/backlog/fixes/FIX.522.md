---
id: "FIX.522"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-15"
---

# FIX.522 — A gate is drawn as a gate in a wall, never the two-white-towers model
## Goal and scope

The user, 2026-11-14, at Before the Gates 15759 (MAPEDIT.562, acceptance broken): "Get rid of that fucking 2 white towers model. Just
get rid of it. It just never fits, never, nowhere. THIS IS NOT A TOWER. ITS JUST A GATE". A place drawn as a gate (icon `gate`: a fort,
a keep, a camp, the way into a complex) is a gate in a wall, everywhere; no tower model stands for a gate, by rule or by hand.

Owned paths: src/runtime/rooms/portal_icon.gd (the gate's own shape), src/shared/rooms/door_look.gd (the entrance looks),
bake/building_fronts.py (the gate front's model), data/props/imported_pieces.json and data/props/meshy_kits/entrances.json (the castle
set's looks), tools/place_by_hand/hand_20261110_broken_road_b5.json and data/overlays/layout_hand.json (15759's hand tower).

## Acceptance

- PortalIcon's gate is the dressed-stone wall with the kit's arch and leaf (the door icon's shape): no round towers.
- A gate front the bake seats takes its culture's gate in a wall, the city gate's pick (GATE_PICKS: elven arch, Numenorean gate arch,
  mannish arch; any other culture the mannish arch), unless its way has a look of its own (skull gate, ruin, guard post, arch).
- The castle look is gone: the castle set's keep and its wall between towers have no entrance look; another way into a fort is
  FORT_GATE, drawn as the gate piece (a gate in a wall).
- 15759 north: no hand tower; the rule's gate (mannish culture: the mannish stone arch on the room's north side line).
- Contract: tests/test_gate_not_towers.py and tests/gate_not_towers_smoke.gd forbid a tower for a gate across code, data and hand
  lines, count 0.

## Validation

tests/test_gate_not_towers.py, tests/test_building_fronts.py, tests/gate_not_towers_smoke.gd, tests/entrance_models_smoke.gd,
tests/door_look_smoke.gd; tools/quick_gate.sh. Needs the package bake (bake/stale.py: edges from door_look.gd and layout_hand.json,
world/planes from building_fronts.py). Visual: the user's look at 15759 after the package.

## Decisions and evidence

- Decided by Fable, 2026-11-14: option A, a gate front takes the city's culture pick (one gate path for town gates and place gates);
  the castle look removed, not remapped (no kind or word match overrides culture, and no later asset drop refills it with towers);
  the own-shape fallback is the door icon's wall, arch and leaf; orc, dunland, natural and unknown cultures take the mannish arch now
  (a later ticket may add their variants). The user may overturn it.
- Count on the shipped bake (data/world/edges.json.gz, 2026-11-14 19:53): ways drawn as a gate with towers = 15 (8 front ways in the
  own shape with its two round towers, 15759 north among them; 7 front/hand ways of the castle look, a hash pick of the castle keep or
  the wall between towers), plus 1 hand line naming a tower for 15759 (MAPEDIT.562's earlier Tower_Intact). After: 0 reachable (the
  own shape has no towers, the castle look has no pieces, no hand line); held by the contract at 0.
- Kept, not this class: TownModel's walled town (corner towers and gatehouses of a whole town) and FenceDoors' timber watchtowers
  beside a palisade gate (Fornost 3933, the West Gate) are towns' walls, not a place's gate model.
- Pre-existing, not this change: entrance_models_smoke fails "in the middle of its footprint" for the stone watchtower on origin/main
  too (checked with this change set aside, 2026-11-14).

## Handoff / resume

Updated: 2026-11-14 (Europe/Paris)
Commit: see branch fix/gate-not-towers
Implemented: gate own shape without towers; gate fronts take GATE_PICKS; castle look removed (FORT_GATE for a fort's other ways);
15759's hand tower dropped; contract tests at 0.
Validation: see the gate line below.
Next action: package bake, then the user's look at 15759.
Blockers / unverified: no capture (needs the bake).
