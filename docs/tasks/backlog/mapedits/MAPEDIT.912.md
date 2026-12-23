---
id: "MAPEDIT.912"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3a6f564fa79a2bedae129d8ecccad956"
requested_at: "2026-11-17T14:01:53Z"
---

# MAPEDIT.912 — west there is some L type crossing of the walls and they build an intersection. there is no corner p

## Request and captured context

```json
{
  "context": {
    "current_room": "3855",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3855"
  },
  "created_at": "2026-11-17T14:01:53Z",
  "description": "west there is some L type crossing of the walls and they build an intersection. there is no corner piece?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3a6f564fa79a2bedae129d8ecccad956",
  "rooms": [
    {
      "authored": {
        "centre": [
          217,
          -13
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          217,
          -13,
          0
        ]
      },
      "key": "mume:2205711",
      "map_id": "3855",
      "mmapper_cell": [
        217,
        -13,
        0
      ],
      "name": "Under the Wall, between the Gates"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T14:01:58.915Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. no storey-0 room west of 3855; corner geometry is the city builder's, not in the baked data Owed: a picture after the next bake (MAPEDIT_912:3855:orbit:270:0.7:40).
