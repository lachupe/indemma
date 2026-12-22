---
id: "MAPEDIT.675"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7289f322c0f94ee860775d14fbd39575"
requested_at: "2026-11-13T21:07:54Z"
closed: "2026-11-14"
---

# MAPEDIT.675 — i guess this whole souther line are hills

## Request and captured context

```json
{
  "context": {
    "current_room": "104177",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "104177"
  },
  "created_at": "2026-11-13T21:07:54Z",
  "description": "i guess this whole souther line are hills",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7289f322c0f94ee860775d14fbd39575",
  "rooms": [
    {
      "authored": {
        "centre": [
          231.0,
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
          231.0,
          -82.0,
          1.85207200050354
        ]
      },
      "key": "mume:5482019",
      "map_id": "104177",
      "mmapper_cell": [
        231,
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

Fixed (hand land). The southern line is hills: LH.50 (232,-83, about 2.0) and LH.51 (230-231,-83, about 1.6) south of South Downs 104177 (about 1.85), and LH.54 (232-233,-85/-84, about 1.3) behind them. Undo: drop LH.50, LH.51 and LH.54 from data/overlays/land_hand.json and bake again. Visual acceptance: pending (no captures or bake taken; hand land shows only after the next bake).
