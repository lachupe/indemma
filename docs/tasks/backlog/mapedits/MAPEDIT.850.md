---
id: "MAPEDIT.850"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8e8515ba2338c21eedb50ac366c391f4"
requested_at: "2026-11-16T00:07:24Z"
closed: "2026-11-18"
---

# MAPEDIT.850 — I've found something! 2783 and its rooms 1s 1e and also up up to the tree, they got to be located on

## Request and captured context

```json
{
  "context": {
    "current_room": "2616",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2616"
  },
  "created_at": "2026-11-16T00:07:24Z",
  "description": "I've found something! 2783 and its rooms 1s 1e and also up up to the tree, they got to be located one east of me! The first room just one east, with an entrance back to the cave, the the rooms S and S E must be either squeezed or just placed into the space available. But they HAVE to be in the world. and there is a cliff, the room S E itself is apparently an overhand over the valley and the river",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8e8515ba2338c21eedb50ac366c391f4",
  "rooms": [
    {
      "authored": {
        "centre": [
          188,
          -68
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
          188,
          -68,
          1.63298237323761
        ]
      },
      "key": "mume:1980846",
      "map_id": "2616",
      "mmapper_cell": [
        188,
        -68,
        0
      ],
      "name": "Hills of Scary"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T00:07:29.663Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
