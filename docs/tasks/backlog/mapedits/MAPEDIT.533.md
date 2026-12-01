---
id: "MAPEDIT.533"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "da8c725863afc4f35ed5036c3e7586c4"
requested_at: "2026-11-09T22:42:22Z"
---

# MAPEDIT.533 — watchhouse should leave openings to actually watch the surroundings

## Request and captured context

```json
{
  "context": {
    "current_room": "12690",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12690"
  },
  "created_at": "2026-11-09T22:42:22Z",
  "description": "watchhouse should leave openings to actually watch the surroundings",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "da8c725863afc4f35ed5036c3e7586c4",
  "rooms": [
    {
      "authored": {
        "centre": [
          285.0,
          -184.0
        ],
        "frame": "space:inside-the-watchtower-2",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:inside-the-watchtower-2",
        "position": [
          285.0,
          -184.0,
          0.0
        ]
      },
      "key": "mume:12850008",
      "map_id": "12690",
      "mmapper_cell": [
        285,
        -184,
        0
      ],
      "name": "Inside the Watchtower"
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
