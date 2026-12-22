---
id: "MAPEDIT.994"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6e98f16ceac98084a48487b33186f216"
requested_at: "2026-11-18T22:10:59Z"
closed: "2026-11-20"
---

# MAPEDIT.994 — I do not quite like the idea, but lets add this room, rooms NW, NE, NN to the instance of the camp, 

## Request and captured context

```json
{
  "context": {
    "current_room": "115248",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "115248"
  },
  "created_at": "2026-11-18T22:10:59Z",
  "description": "I do not quite like the idea, but lets add this room, rooms NW, NE, NN to the instance of the camp, instance NNN. This will allow us to place the other piece of the puzzle into the world",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6e98f16ceac98084a48487b33186f216",
  "rooms": [
    {
      "authored": {
        "centre": [
          511,
          -155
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
          511,
          -155,
          1.78923237323761
        ]
      },
      "key": "mume:11617832",
      "map_id": "115248",
      "mmapper_cell": [
        511,
        -155,
        0
      ],
      "name": "Trail to a Camp"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T22:11:04.274Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Trail to a Camp 115248, Blackened Trail near a Camp 115249 (the way between), Burning Knoll 115250 (NW), Small Knoll 115252 (NE) and Trail before a Bloody Gate 115251 (NN) added to the orc camp's instance space:trail-in-the-camp; its way in is now north from Road before a Large Camp 115247 (the portal stands in 115248's cell, so the cells north of the road are free for the hill rooms 123120/123121). MAPEDIT.73 G's walled-town icon kept. Spec tools/place_by_hand/hand_20261119_dol_guldur.json (applied with --force: it takes over the MAPEDIT.73 G icon entry). Undo: drop the trail-in-the-camp line of the spec (and put back MAPEDIT.73 G's icon entry). Visual acceptance: pending.
