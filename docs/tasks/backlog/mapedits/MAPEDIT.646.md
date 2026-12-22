---
id: "MAPEDIT.646"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e01d9ccb6ef5f85dbc1a2234ed727e8b"
requested_at: "2026-11-13T20:40:35Z"
closed: "2026-11-14"
---

# MAPEDIT.646 — this whole area appears to be fully misread. this room, N, NW, NE - is all plains, thought elevated.

## Request and captured context

```json
{
  "context": {
    "current_room": "4318",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4318"
  },
  "created_at": "2026-11-13T20:40:35Z",
  "description": "this whole area appears to be fully misread. this room, N, NW, NE - is all plains, thought elevated. Rooms with the room name scarp are slopy steep edges of the plateau. So, N ALL E ALL S ALL W, if you draw a line like this - all this is a plains on a plateu. E, E N, E S is a gully, which cuts the edge of the plateu and builds a gully in the scarp. area to the south, where the trail is is low lands already, i guess. REREAD THE WHOLE AREA",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e01d9ccb6ef5f85dbc1a2234ed727e8b",
  "rooms": [
    {
      "authored": {
        "centre": [
          227.0,
          -64.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          227.0,
          -64.0,
          0.357294499874115
        ]
      },
      "key": "mume:10197620",
      "map_id": "4318",
      "mmapper_cell": [
        227,
        -64,
        0
      ],
      "name": "Edge of Scarp"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome 2026-11-14 (batch 3 Midgewaters, branch mapedit/batch3-midgewater)

Fixed (heights). The plateau above the trail by statements: HS.645 (Edge of Scarp 4318 shares one level with the plains north and north-west of it, Windswept Plains 4319 and 4320), HS.646-648 (4318 at least 9, thirty feet, over Trail along the Marsh 3487 south and 3489 west; 4320 at least 9 over 3489), the gully that cuts the scarp rising from its mouth: HS.651 (Brush-filled Gully 4317 at least 4.5 over Mouth of Gully 3486), HS.652 (4328 at least 2 over 4317); the trail rooms below lowland (HS.649, 650 level along the marsh; 647-659 for the trail further east, MAPEDIT.647-653). Today the bake had the plateau edge 4318 at 1.6 over the trail's 0.6 and the trail room 3489 at 9.0, above the plateau. What stays FIX.499's (a cliff or scarp the words name drawn as a face, and the panel's Drawn line claiming only what is drawn): the class fix, not hand data. Undo: drop HS.645-652 from data/overlays/heights_hand.json and bake again. Visual acceptance: pending (no captures taken; heights show after the next bake).
