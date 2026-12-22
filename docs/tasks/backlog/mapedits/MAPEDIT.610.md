---
id: "MAPEDIT.610"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2f134159a2541a3a2b7b02a0bfe76154"
requested_at: "2026-11-13T19:16:54Z"
closed: "2026-11-14"
---

# MAPEDIT.610 — squeeze this room into southern

## Request and captured context

```json
{
  "context": {
    "current_room": "3915",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3915"
  },
  "created_at": "2026-11-13T19:16:54Z",
  "description": "squeeze this room into southern",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2f134159a2541a3a2b7b02a0bfe76154",
  "rooms": [
    {
      "authored": {
        "centre": [
          218.0,
          -7.0
        ],
        "frame": "space:fornost-erain",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          218.0,
          -7.0,
          0.0
        ]
      },
      "key": "mume:10342579",
      "map_id": "3915",
      "mmapper_cell": [
        218,
        -7,
        0
      ],
      "name": "In the Pool"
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

## Triage 2026-11-14 (arch)

Superseded by MAPEDIT.611: the user withdrew it ("or actually dont squeeze it into southern room. There is enough space."). No edit; In the Pool 3915 keeps its full cell.
