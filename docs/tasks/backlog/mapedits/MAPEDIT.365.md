---
id: "MAPEDIT.365"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9b8f2caa06db476d8ce579080ec76542"
requested_at: "2026-11-07T00:40:41Z"
closed: "2026-11-15"
---

# MAPEDIT.365 — this and norther rooms are an instance, actually a tree

## Request and captured context

```json
{
  "context": {
    "current_room": "121459",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "121459"
  },
  "created_at": "2026-11-07T00:40:41Z",
  "description": "this and norther rooms are an instance, actually a tree",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9b8f2caa06db476d8ce579080ec76542",
  "rooms": [
    {
      "authored": {
        "centre": [
          209,
          -114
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
          209,
          -114,
          2.92204475402832
        ]
      },
      "key": "mume:4119350",
      "map_id": "121459",
      "mmapper_cell": [
        209,
        -114,
        0
      ],
      "name": "Inside a Tree"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:40:46.620Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A, 2026-11-07. Inside a Tree 121459 and Hole in a Tree 121460 are the instance space:inside-a-rotten-tree (door icon, front 121458 north). The first landing (the combined landing of 2026-11-07) left it out: with 121459 gone from (209,-114) the displaced stand of In a Thistle Patch 121461 beside 120843 failed the release bake's pits check (a ringed stand). Now its stand space is turned down and 121461 stands in (209,-114), the cell the tree freed (its MMapper cell is (202,-117)); the bake's pits check decides. Spec tools/place_by_hand/hand_20261107_greenway.json. Undo: drop the instance, the rejection and the 121461 room line. Visual acceptance: pending the user's look.
