# 0414 — The coast stands back from every dry room; decks, bridges and rooms of water keep their water
Status: accepted
Date: 2026-12-17   Decided by: the user (via the coordinator)
Tags: land, water, bake   Tickets: FIX.673

## Evidence
FIX.673, the user's decision of 2026-12-17. Asked about the Lhun coast north of the Grey Havens, where Arda's sea covers a strip of
dry rooms, the user chose "Coast stands back (Recommended)", offered as: "Land-stage rule: the coastline is carved back from every
dry room with a natural wandering shore, keeping water under decks and bridges, ratchet to 0. One bake; the whole Lhun coast strip
visibly becomes shore instead of rooms standing in the sea." The shader-only option was rejected.

The user added, the same day: "But keep in mind the rooms where you can wander. This exceptions at the golf of luhn, about 2 rooms
of the actual coast".

## Context
Arda's classes (bake/land/arda.py) put the sea over a strip of MUME's dry rooms two to four rooms wide on the Lhun coast (the trail
from Harlond East Gate 1122 north to 221, the island 104366-104368): 82 dry plates held sea in their rectangle on the world of
2026-12-17, the land shader showed it round 1122's gate model, and the far tiles drew those rooms as standing in the sea. The land
stage cleared water only under the spaces' footprints (clear_footprint_classes()); the coast carve's `protected` only stopped the
carve. The census of the 82 is in FIX.673's record.

The rooms one can be in out in the gulf, about two rooms off the coast, are rooms of water by their terrain (the Gulf of Lhun rooms
104377-104383, the shallows 110682-110684 and 110704, the surf 110692 and 110694); the one dry plate standing in the water, 110637
Broad Pier, is a deck (a quay of planks, the settle input's `deck_fronts` "wharf"). Their water is kept by those facts.

## Decision
- The land stage takes the sea out of the rectangle of every room of the world on storey 0 that keeps no water
  (bake/land/land_blend.py stand_back()). A room keeps its water when its terrain is water, it is a deck over the water
  (`deck_front`, the client's waterfront deck or wharf) or one of the settle's floors (its bridges and decks).
- Round a room the sea stood in, the land reaches out into the sea with a wandering, soft outline (STAND_BACK: radius 0.45 cells,
  wander 0.25, soft 0.3; the coast carve's wander()), so a strip of such rooms becomes a shore, never squares on the cells' lines.
  The land not laid by a room rises toward that room's level by the same weight.
- The land never enters the rectangle of a room that keeps its water: a shore meets a room of water, a deck or a bridge on its side.
- Only the sea (the water joined to the box's edge, bake/land/sea.py) is taken back; lakes and rivers are left. A room whose
  rectangle the sea left alone keeps its shore as it was.
- The exceptions come from facts the rooms carry (terrain, deck, bridge), never from a list of rooms.
- The release verify counts the dry plates holding sea (checks.py verify_dry_plates_sea, `dry_plates_sea`): 0, a defect on any.

- Amended 2026-12-23 (FIX.1375, the Mapedit lead's decision): the land never reaches out across a side the user listed as open sea
  (ADR 0499, "Special sides": 110563, 110700, 110704 and the other rows of the hand list; the user, 2026-10-04: "Shoreline rule is a
  mistake and only exceptions should be treated differently"). The exception is that list of his, not a list of rooms of this rule's;
  the room's own rectangle stays land. Across the side the sea keeps a wandering trace in its first texel, and the cut fades past the
  side's ends.

## Why
The rooms are MUME's walkable land; the sea of a heightmap fitted round them must not stand in them. One rule at the land stage
fixes the classes every reader takes (the near land, the far tiles, the sea mask), where a shader change would fix one model's pad.

## Consequences
- One bake: the Lhun coast strip north of the Grey Havens becomes a shore along MUME's water rooms; 1122 and 1365 show no water.
- Fact row `land.coast_stands_back` (docs/contracts/facts.json), owner bake/land/land_blend.py:stand_back.
- Open: 74 dry plates hold lake water (blue at the sea's value, not joined to the sea); not the coast's, not changed here.

## Sources
FIX.673; bake/land/land_blend.py; bake/land/land_stage.py; bake/verification/checks.py; tests/test_coast_stands_back.py.
