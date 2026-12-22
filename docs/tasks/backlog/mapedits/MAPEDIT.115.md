---
id: "MAPEDIT.115"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.115"
owner: "unassigned"
request_id: "51a190addc495b796b84fbf10d121cfc"
requested_at: "2026-10-25T21:25:27Z"
closed: "2026-11-15"
---

# MAPEDIT.115 — east hier is also barelly blocked. just some small ruined wall, which does not block anything

## Request and captured context

```json
{
  "context": {
    "current_room": "6973",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6973"
  },
  "created_at": "2026-10-25T21:25:27Z",
  "description": "east hier is also barelly blocked. just some small ruined wall, which does not block anything",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "51a190addc495b796b84fbf10d121cfc",
  "rooms": [
    {
      "authored": {
        "centre": [
          383.0,
          -74.0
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
          383.0,
          -74.0,
          2.25033974647522
        ]
      },
      "key": "mume:9599274",
      "map_id": "6973",
      "mmapper_cell": [
        383,
        -74,
        0
      ],
      "name": "Gravelly River Bank"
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

## Status 2026-10-26 (coordinator, from FIX.296's census)

Fixed by the closed-sides fix (FIX.296, 2026-10-26): 6973 east wall 3 -> 6 pieces. Waits for the user's look whether it now reads as blocked.
