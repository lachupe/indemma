---
id: "MAPEDIT.1089"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "22b12d8841c708e8864b0ae15a433334"
requested_at: "2026-11-19T01:25:34Z"
closed: "2026-11-27"
---

# MAPEDIT.1089 — west needs to be a proper entrance

## Request and captured context

```json
{
  "context": {
    "current_room": "111659",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111659"
  },
  "created_at": "2026-11-19T01:25:34Z",
  "description": "west needs to be a proper entrance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "22b12d8841c708e8864b0ae15a433334",
  "rooms": [
    {
      "authored": {
        "centre": [
          591,
          -70
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          591,
          -70,
          3.1003737449646
        ]
      },
      "key": "mume:10610681",
      "map_id": "111659",
      "mmapper_cell": [
        591,
        -70,
        0
      ],
      "name": "Burned Valley"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:25:39.824Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The Blackened Outpost instance is drawn as a walled orc camp (icon town, as the Dol Guldur camp, MAPEDIT.73 G) in its cell (590,-70). Its three ways reach that cell from three sides: west from Burned Valley 111659, east from By a Gate 111503 and north from Ledge above an Outpost 112378. Spec hand_20261119_emyn_nu_fuin.json (--force over the hand's outpost entry, keeping its display and added rooms). Undo: drop the blackened-outpost line. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Woah, perfect example for the special objects. icon is totally broken

## The user's report 2026-11-22 and the fixes (fix/gems-s1122i)

The user's words: (1) "112378 is the 'ledge above an outpost', it is however quite on the same level"; (2) "the camp is quite dark,
does not fit the terrain well"; (3) "The eastern exit has an outside gate, for some reason. I mean, additional one"; (4) "opening west
gate does not work".

1. Height: HS.718 (heights_hand.json): 112378 at least 4.5 m over 112379 ("the top of the slope is no more than fifteen feet away"),
   a room of the camp's space, so it names the camp's bed (bake/gem_nodes.py stand_in). Main had the ledge 0.7 m over the bed (15.29 over
   14.58). The way down into the camp's south gap is laid as a stair or a climb by the fit (socket_fit.stairs()). Rides the next bake.
   Mechanism gap noted: the readings give no fact for a room beside an instance (112378's "Below lies a broad valley" read nothing).
2. Dark: a look, not a mechanism. The branch's `lift: true` raises the model's mean (0.156 luminance, area weighted) to
   GemStand.LEAST_BRIGHTNESS 0.45 (x2.9 on the room's tint). The model brings its own brown ground plate (40% of its area, 0.19); the
   remaining misfit is that square plate on the burned valley. Proposal for the user: after the bake's picture, either `base: sunk` (the
   plate let into the land) or a lighter lift; no regeneration.
3. Extra east gate: the branch's PalisadeRing.leads_into() (a model gem holds the door of every way into its space; the room's side hangs
   no second leaf) covers 111659 west, for every gem; the found.json waymarks at 111659 west and 112378 north are already FRONTED
   (GemStand.way_piece()). A smoke check now holds the rule for a model gem (tests/gem_stand_smoke.gd).
4. West gate does not open: the model's gates are leaves painted into the mesh; nothing in the game can swing them, and no leaf is hung
   for a model gem (hang_gates() only hangs a ring's). The mechanism is S7 / FEAT.324 (a leaf node `leaf_<dir>_<room>` cut with
   tools/blender/door_leaves.py and turned by the exit's state), not built. Now a rule: tools/gem_spec.py fails every shut way without its
   leaf node (the outpost's 111503 east and 111659 west, the castle of 562's 15759 north and 15757 west). Next: S7, one session.

Captures after the bake: 112378 looking north down onto the camp (the ledge over it, the way down to the south gap); 111659 looking west
(one gate only, the camp's); 111503 looking east (the front gate, the camp's colour against the valley); one high view of (590,-70).
