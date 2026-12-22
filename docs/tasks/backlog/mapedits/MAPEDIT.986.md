---
id: "MAPEDIT.986"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d911330d5accede8ec3d500a5c003dff"
requested_at: "2026-11-18T21:40:51Z"
closed: "2026-12-12"
---

# MAPEDIT.986 — this has to be a 4 way bridge

## Request and captured context

```json
{
  "context": {
    "current_room": "34325",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "34325"
  },
  "created_at": "2026-11-18T21:40:51Z",
  "description": "this has to be a 4 way bridge",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d911330d5accede8ec3d500a5c003dff",
  "rooms": [
    {
      "authored": {
        "centre": [
          107,
          -207
        ],
        "frame": "space:moria",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:moria",
        "position": [
          107,
          -207,
          0
        ]
      },
      "key": "mume:8955762",
      "map_id": "34325",
      "mmapper_cell": [
        107,
        -207,
        0
      ],
      "name": "Durin's Way"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T21:40:56.855Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
