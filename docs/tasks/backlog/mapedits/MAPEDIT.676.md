---
id: "MAPEDIT.676"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d600453fec8cf4689295a6c807fb2ff9"
requested_at: "2026-11-13T21:08:28Z"
closed: "2026-11-14"
---

# MAPEDIT.676 — Mmm, hills runs to the west and south form here

## Request and captured context

```json
{
  "context": {
    "current_room": "104174",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "104174"
  },
  "created_at": "2026-11-13T21:08:28Z",
  "description": "Mmm, hills runs to the west and south form here",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d600453fec8cf4689295a6c807fb2ff9",
  "rooms": [
    {
      "authored": {
        "centre": [
          228.0,
          -82.0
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
          228.0,
          -82.0,
          1.33024799823761
        ]
      },
      "key": "mume:7421704",
      "map_id": "104174",
      "mmapper_cell": [
        228,
        -82,
        0
      ],
      "name": "South Downs"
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

## Outcome 2026-11-14 (batch 4 Old East Road, branch mapedit/batch4-east-road)

Fixed (hand land). The low ridge of South Downs 104174 ("the hills rise up and form a low ridge that runs north and south") runs on to the south: LH.52 (229,-83, about 1.5) and LH.53 (229-230,-85/-84, about 1.0). West of it the room 104173 and the hills of the map already stand. Undo: drop LH.52 and LH.53 from data/overlays/land_hand.json and bake again. Visual acceptance: pending (no captures or bake taken; hand land shows only after the next bake).
