---
id: "FEAT.316"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FEAT.316 — On-screen labels and texts in third person: configurable, and shown by distance tied to the dial and zoom
## Goal and scope

The user, 2026-11-18 ("important"): "We need to make these labels and texts appearing on the screen in third person
configurable. Maybe also distance dependent (distance and dial: if the dial is high, the distance of rendering may also
be high; zoomed in to the char, the distance is low)."

Every label and text drawn over the world in third person (place names such as "Tharbad", room/zone names, mob and
player names, exit letters, other overlays): list them, then
1. Settings (in the third-person group of FEAT.309 point 2): each kind on/off, and a size.
2. A show distance per kind that follows the distance dial and the zoom: zoomed in close, only near labels; dial high
   or zoomed out, far ones too. One rule (DistanceDial), no per-label constants.

## Acceptance

- Each kind of label can be turned off and resized in Settings, at once and kept over a restart.
- Close to the figure, far labels are not drawn; with the dial high they reach further.

## Validation

Rule tests (each setting reaches its labels; the distance rises with the dial), quick_gate, handover_check, pictures
close and far. Client only.

## Inventory (2026-11-19)

Drawn over the world (3D text) and covered by the five kinds of `LabelKinds` (src/runtime/bodies/label_kinds.gd):

| Kind (setting) | What | Where drawn |
|---|---|---|
| places | place and region names ("Tharbad") on the far map | `PlaceLabelView` (SteadyLabel) |
| figures | names of mobs, players, NPCs | `Nameplate` via `EntityView.name_plate()` |
| things | names of items and herbs on the ground; words over a corpse | `GroundItemsView.place_icons()` (Label3D, `face()`); `ContainerView.words_over()` |
| exits | words at exits, doors, gates, hatches, DEATHTRAP, climb/fall words; the up/down arrows; the far ways' words; flee marks | `RoomExits.marker_label()` (callers: RoomExits, RoomDoors, RoomHedges, MapRoomView); `MapRoomView.way_arrow()`; `FarWays`; `FleeMarks` (Nameplate) |
| letters | the walking letters at the exits | `ThirdPersonKeys.show()` (SteadyLabel) |

Not covered, not over the world: HUD panels and 2D overlays (target bar, info bar, floating messages, prop tooltip,
thing card, group asks, target marker, social icons) and the editor's review marks.

## Decisions (job, 2026-11-19)

- Third person only. The high view and the eyes keep the words as they were (the plates' fade 70-130, the exit words'
  visibility range 65, the ground items' fade stay as outer limits); the rule did not fit the high view without change
  (its camera size is 21, which would shorten every reach).
- One rule: `DistanceDial.label_reach(dial, kind, seen_size, tier)` = the kind's base (data/render/distance_dial.json
  `labels`) x the tier factor x seen size / 36 held in 0.25..12. A word shrinks out over the last quarter of its reach
  (cheap fade); distance is on the ground plane from the figure.
- Settings: Settings > Interface > "Labels in third person: <kind>" (Show, Small / Normal / Large), client-wide in
  map-loader.json ("label_kinds"), applied at once.

## Handoff / resume

Updated: 2026-11-18 CET
Next action: inventory of the labels drawn in third person.
