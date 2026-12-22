---
id: "MAPEDIT.746"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "52a4345f04550ff09f10dbaad44d9dc1"
requested_at: "2026-11-14T16:19:57Z"
closed: "2026-11-20"
---

# MAPEDIT.746 — texitsd W N E not blocked

## Request and captured context

```json
{
  "context": {
    "current_room": "5445",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5445"
  },
  "created_at": "2026-11-14T16:19:57Z",
  "description": "texitsd W N E not blocked",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "52a4345f04550ff09f10dbaad44d9dc1",
  "rooms": [
    {
      "authored": {
        "centre": [
          290,
          -85
        ],
        "frame": "space:the-stoor-village",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-stoor-village",
        "position": [
          290,
          -85,
          0
        ]
      },
      "key": "mume:13930623",
      "map_id": "5445",
      "mmapper_cell": [
        290,
        -85,
        0
      ],
      "name": "Source of the River"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:20:03.070Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): data/overlays/sides_hand.json line stoor-river-gorge (cliff): the closed sides of the Stoor village river rooms: 5444 south and west, 5445 west, north and east, 5441 north, 5442 east and south, 5443 north, west and south ("the mighty canyon walls", "a gorge sixty feet deep. The cliffs rise sheerly"). Shows after the bake. Undo: drop the line. Visual acceptance: pending.
