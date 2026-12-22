---
id: "MAPEDIT.599"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f3d962edf3cb9f475c9bfa4de888a531"
requested_at: "2026-11-13T18:57:36Z"
closed: "2026-11-14"
---

# MAPEDIT.599 — this room may be full size, as well as room 1e

## Request and captured context

```json
{
  "context": {
    "current_room": "3883",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3883"
  },
  "created_at": "2026-11-13T18:57:36Z",
  "description": "this room may be full size, as well as room 1e",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f3d962edf3cb9f475c9bfa4de888a531",
  "rooms": [
    {
      "authored": {
        "centre": [
          222.0,
          -6.25
        ],
        "frame": "space:fornost-erain",
        "size": [
          1.0,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          222.0,
          -6.0,
          0.0
        ]
      },
      "key": "mume:14619252",
      "map_id": "3883",
      "mmapper_cell": [
        222,
        -6,
        0
      ],
      "name": "Post Office"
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

## Outcome 2026-11-14 (batch 1 Fornost, branch mapedit/batch1-fornost)

Fixed. The Post Office 3883 full size in its cell 222,-6 and the Small Bakery 3882 (room 1e) full size at 223,-6 (tools/place_by_hand/fornost.json: their lines were the south half of the cell, the north halves held Ticar's Home and the Alchemy Laboratory, now a legend home that takes no cell). Undo: put back the two lines of fornost.json as at 6c7597a19. Visual acceptance: pending (no captures taken; the preview bake checked the hand lines hold).
