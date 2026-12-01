---
id: "MAPEDIT.1093"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "27d3909250ba3658ce6324f2090e3168"
requested_at: "2026-11-19T01:29:59Z"
stage: "shots"
stage_note: "triage 2026-12-01: a landing or hand spec names it; verify pictures before the user"
---

# MAPEDIT.1093 — this chasm may be more natural. without this strange walls

## Request and captured context

```json
{
  "context": {
    "current_room": "112026",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112026"
  },
  "created_at": "2026-11-19T01:29:59Z",
  "description": "this chasm may be more natural. without this strange walls",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "27d3909250ba3658ce6324f2090e3168",
  "rooms": [
    {
      "authored": {
        "centre": [
          599,
          -75
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          599,
          -75,
          2.56283974647522
        ]
      },
      "key": "fp:56682a7f1c87",
      "map_id": "112026",
      "mmapper_cell": [
        599,
        -75,
        0
      ],
      "name": "Bottom of a Chasm"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:30:04.473Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
