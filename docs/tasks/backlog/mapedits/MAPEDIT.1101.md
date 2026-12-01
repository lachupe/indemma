---
id: "MAPEDIT.1101"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0183e0c9b1aa45f98827e58a885a2a69"
requested_at: "2026-11-19T23:44:45Z"
stage: "shots"
stage_note: "triage 2026-12-01: a landing or hand spec names it; verify pictures before the user"
---

# MAPEDIT.1101 — the water is actually coming from the east

## Request and captured context

```json
{
  "context": {
    "current_room": "8552",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8552"
  },
  "created_at": "2026-11-19T23:44:45Z",
  "description": "the water is actually coming from the east",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0183e0c9b1aa45f98827e58a885a2a69",
  "rooms": [
    {
      "authored": {
        "centre": [
          458,
          -38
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
          458,
          -38,
          21.7527179718018
        ]
      },
      "key": "mume:7370051",
      "map_id": "8552",
      "mmapper_cell": [
        458,
        -38,
        0
      ],
      "name": "Mountain River"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T23:44:50.468Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
