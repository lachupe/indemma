---
id: "MAPEDIT.118"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.118"
owner: "unassigned"
request_id: "430473103e8bb82aa15aef03df170b21"
requested_at: "2026-10-25T21:29:46Z"
closed: "2026-11-02"
---

# MAPEDIT.118 — Exit east is not blocked whatsoever.

## Request and captured context

```json
{
  "context": {
    "current_room": "7649",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7649"
  },
  "created_at": "2026-10-25T21:29:46Z",
  "description": "Exit east is not blocked whatsoever.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "430473103e8bb82aa15aef03df170b21",
  "rooms": [
    {
      "authored": {
        "centre": [
          429.0,
          -52.0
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
          429.0,
          -52.0,
          18.0842399597168
        ]
      },
      "key": "mume:759656",
      "map_id": "7649",
      "mmapper_cell": [
        429,
        -53,
        0
      ],
      "name": "Foothills of the Grey Mountains"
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

Fixed by the closed-sides fix (FIX.296, 2026-10-26): 7649 east (a 2.7 step on a walkable slope, read as open) 2 rim stones -> 23 rock masses. Waits for the user's look.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
