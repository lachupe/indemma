---
id: "MAPEDIT.1040"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "acbbe84c75fe5e8de052b4741db73bb1"
requested_at: "2026-11-19T00:05:22Z"
closed: "2026-11-20"
---

# MAPEDIT.1040 — this room, room 1e and 1e d - all three in an instance and place between rooms

## Request and captured context

```json
{
  "context": {
    "current_room": "101802",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "101802"
  },
  "created_at": "2026-11-19T00:05:22Z",
  "description": "this room, room 1e and 1e d - all three in an instance and place between rooms",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "acbbe84c75fe5e8de052b4741db73bb1",
  "rooms": [
    {
      "authored": {
        "centre": [
          492,
          -89
        ],
        "frame": "space:an-animal-paddock",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          491,
          -78,
          2.38620924949646
        ]
      },
      "key": "mume:10588451",
      "map_id": "101802",
      "mmapper_cell": [
        492,
        -89,
        0
      ],
      "name": "An Animal Paddock"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:05:27.594Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_beorn_lands.json: An Animal Paddock 101802 and Inside a Large Farmhouse 101803 (whose way down leads to no mapped room) an instance, not a miniature, drawn on the border between A Pasture near a Farmhouse 101771 and Overgrown Fields 104517. Undo: drop the line. Visual acceptance: pending.
