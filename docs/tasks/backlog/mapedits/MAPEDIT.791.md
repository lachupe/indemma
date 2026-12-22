---
id: "MAPEDIT.791"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2a9ccccf76c2cf86bade0ae7cc402be7"
requested_at: "2026-11-14T23:56:53Z"
closed: "2026-11-20"
---

# MAPEDIT.791 — north is fully open

## Request and captured context

```json
{
  "context": {
    "current_room": "8291",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8291"
  },
  "created_at": "2026-11-14T23:56:53Z",
  "description": "north is fully open",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2a9ccccf76c2cf86bade0ae7cc402be7",
  "rooms": [
    {
      "authored": {
        "centre": [
          461,
          -56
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
          461,
          -56,
          13.4714670181274
        ]
      },
      "key": "mume:7217574",
      "map_id": "8291",
      "mmapper_cell": [
        461,
        -57,
        0
      ],
      "name": "Rocky Path"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:56:58.707Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): data/overlays/sides_hand.json line slag-pit-rock-path (rock): A Slag Pit 101262 east and Rocky Path 8291 north, the two open sides facing the same empty cell. Undo: drop the line. Visual acceptance: pending.
