---
id: "FEAT.156"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.156"
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.156 — Place labels round 2: hide unrevealed places, notable rooms, region style, entrance arrows
## Goal and scope

The user's look at FEAT.137 P5 (the place labels; shots in `storage/captures/labels-p5/`), 2026-10-29, carried to a ticket of
its own once P5 landed as it was (the coordinator: "the user accepts the labels as they are ... your changes as an
improvements ticket"):

1. Far map: "Carn Dum is not on the map though, is it? It is the citadel of Angmar, it should be hidden." Its label also
   stood east of the Misty Mountains. Hide places the game does not reveal by a rule from the data; find why the anchor
   landed wrong and check every label's anchor.
2. Minimap zoomed out (5 px a square): "more places should show up ... bree weapon shop is real cool", not cluttered: a
   notable tier (shops, inns, guilds, post offices), priority region > town > notable with overlap culling, region names
   larger and brighter on a dark outline, notable names smaller and lighter.
3. Minimap close up (20 px): "a bit of arrows showing some entrances ... careful, not to get it too overpainted ... from
   certain very close distance": entrance arrows for instance, cave and town ways in, from a close zoom on.

Owned paths: `src/runtime/map/place_labels.gd`, `src/runtime/hud/minimap.gd` (names, entrance arrows), `src/runtime/world/place_label_view.gd`,
`tests/place_labels_smoke.gd`, `tests/place_label_view_smoke.gd`, `tests/minimap_smoke.gd`. Discovery still hides every
trace of an unentered room (AGENTS.md) for every new label and arrow.

## Acceptance

- No label in any view for a place whose rooms all lie in a part of the map no exit joins to the main world (SpaceRules'
  "special" rule / family, kept in found.json): Carn Dum, Angmar, Valinor's halls; nor a notable room or way in there.
- The far map writes no candidate the world draws nowhere (an anchor in a frame with no icon in the world); of places
  hung at one icon, the icon keeps the one its space is named for.
- Minimap: tier 4 notable rooms (mob flags SHOP/*_SHOP, RENT, *GUILD; MAIL only in a room named post/mail/courier) from
  5 px a square, by their own names; proper-named spaces now tier 5 (14 px); within a tier the regions first; region
  names +3 px, brighter, 5 px rim; notable names -1 px, cooler.
- Entrance arrows from 16 px a square for a space whose front icon is door, cave, gate, town or village, only once both
  rooms of the way are discovered and the way in is known.

## Validation

`tests/place_labels_smoke.gd` (visibility rule, notable tier, culling by priority with per-style boxes, entrance rule),
`tests/place_label_view_smoke.gd` (no far label for a place the world does not draw), `tests/minimap_smoke.gd`;
`tools/quick_gate.sh place_labels_smoke place_label_view_smoke minimap_smoke`. Pictures: capture.sh in
`storage/captures/labels-p5-r2/` (before origin/main, after this branch), side by side via `sbs.py` there.

## Decisions and evidence

- Carn Dum's cause: its 98 rooms (74 "Angmar") are one of 37 parts no exit joins to the main world; MMapper parked them at
  x 427..447, y -128..-119, among Lorien and the Anduin. SpaceRules makes the part `space:angmar` (rule special, S-1), which
  the world claims nowhere, so `stand_of()` gave INF and the far label fell back to the MMapper cell.
- Every other label checked (anchor cell, stand, frames of its rooms; 2026-10-29 probe): none other in a special part. The
  Barrow-downs' rooms are all in `space:the-old-forest` (displaced, a door icon) and hung at the Old Forest's icon; now the
  icon keeps the Old Forest and the Barrow-downs have no far spot (the world draws them only inside that instance). Other
  remarks, not faults: Tharbad's anchor (The Nen Kalthar, 246,-173) is ~25 cells east of the town's rooms (221,-190);
  Moria's (Threshold of Moria, 389,-155) is its east gate; Lorien's its forest border. Those are registry data (FEAT.137 P1).
- The far map keeps the registry's order (towns before the rivers and ranges): with regions first, the Bruinen, the Old
  Forest and the Misty Mountains covered Rivendell, Bree, Hobbiton and Moria at the whole-map view. Region-first is the
  minimap's (`PlaceLabels.regions_first()`).
- No bank: the map has no bank flag, and no bank room by name.

## Handoff / resume

Updated: 2026-10-29 CET
Commit: branch feat/labels-improve (code at c7b5c8e2c plus the test fix after it)
Implemented: all three parts of the scope (see Acceptance).
Validation: quick gate PASSED (place_labels_smoke, place_label_view_smoke, minimap_smoke, architecture_smoke,
scripts_compile_smoke, 9 Python modules). Pictures, left origin/main, right this branch, 1600 px:
`storage/captures/labels-p5-r2/*.jpg` (six minimap views, far-whole, far-angmar-fornost, far-misty-mountains).
Next action: the user's look at the pictures; then land.
Blockers / unverified: the in-game minimap with discovery on was not looked at (the captures show every room); the
thresholds (notable from 5 px, arrows from 16 px) are first choices.
Proposed TODO / changelog text: Place labels: Carn Dum and other places no exit reaches are no longer named; the minimap
names shops, inns, guilds and post offices when zoomed out, writes regions larger, and marks the ways into instances,
caves and towns close up.

## Refresh 2026-12-22

On main: src/runtime/map/place_labels.gd, with `regions_first()` for the minimap. "Then land" is over. Open: an independent review and the named checks (tests/place_labels_smoke.gd, tests/minimap_smoke.gd).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
