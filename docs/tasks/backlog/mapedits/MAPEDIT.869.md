---
id: "MAPEDIT.869"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5cd2f86f9ddb1c7ecf7728461de2fb66"
requested_at: "2026-11-16T21:03:32Z"
closed: "2026-11-18"
---

# MAPEDIT.869 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "110068",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110068"
  },
  "created_at": "2026-11-16T21:03:32Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5cd2f86f9ddb1c7ecf7728461de2fb66",
  "rooms": [
    {
      "authored": {
        "centre": [
          397.75,
          -5
        ],
        "frame": "space:northern-entrance-of-the-last-homely-home",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          397,
          -19,
          0
        ]
      },
      "key": "fp:ff88421ae27e",
      "map_id": "110068",
      "mmapper_cell": [
        397,
        -6,
        0
      ],
      "name": "Small Temple for Elbereth"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:03:34.729Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17): Fixed on mapedit/batch-854 (spec tools/place_by_hand/mapedit854_rivendell_legend_homes.json): Small Temple for Elbereth 110068 a legend home like Rivendell's others (display instance, family legend, door at 105227 west), so it takes no cell in the Northern Entrance miniature or the house. Undo: drop its space entry. Not seen on pictures yet: previews are off (the user, 2026-11-17); check after the landing.
