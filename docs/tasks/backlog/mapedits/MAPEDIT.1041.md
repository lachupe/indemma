---
id: "MAPEDIT.1041"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9578ede7e4c11585bee8fedd9fcf2766"
requested_at: "2026-11-19T00:06:10Z"
closed: "2026-11-20"
---

# MAPEDIT.1041 — squeeze into west

## Request and captured context

```json
{
  "context": {
    "current_room": "9573",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9573"
  },
  "created_at": "2026-11-19T00:06:10Z",
  "description": "squeeze into west",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9578ede7e4c11585bee8fedd9fcf2766",
  "rooms": [
    {
      "authored": {
        "centre": [
          518,
          -62
        ],
        "frame": "space:homestead-road",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:homestead-road",
        "position": [
          518,
          -62,
          0
        ]
      },
      "key": "fp:1faeba7639bd",
      "map_id": "9573",
      "mmapper_cell": [
        518,
        -62,
        0
      ],
      "name": "Bear Trap"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:06:16.116Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_beorn_lands.json: Bear Trap 9573 squeezed into the east half of Chieftain's Home 9568's cell (its way west), the home in the west half. Undo: drop the two lines. Visual acceptance: pending.
