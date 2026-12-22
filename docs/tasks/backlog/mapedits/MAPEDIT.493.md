---
id: "MAPEDIT.493"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e0fff34384e626de6dbca2c07061ea6f"
requested_at: "2026-11-07T17:30:33Z"
closed: "2026-11-20"
---

# MAPEDIT.493 — move this and western room one east

## Request and captured context

```json
{
  "context": {
    "current_room": "11533",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11533"
  },
  "created_at": "2026-11-07T17:30:33Z",
  "description": "move this and western room one east",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e0fff34384e626de6dbca2c07061ea6f",
  "rooms": [
    {
      "authored": {
        "centre": [
          214.25,
          -190.0
        ],
        "frame": "space:tharbad",
        "size": [
          0.5,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          214.0,
          -190.0,
          0.0
        ]
      },
      "key": "mume:93037",
      "map_id": "11533",
      "mmapper_cell": [
        215,
        -191,
        0
      ],
      "name": "Entrance of the Thirsty Ranger's Inn"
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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already holds, no edit: The Thirsty Ranger's Inn 11532 and its Entrance 11533 stand one east (the two halves of 215,-190) (tharbad.json MAPEDIT.493 lines). Undo: drop those lines. Visual acceptance: pending.
