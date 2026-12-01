---
id: "MAPEDIT.1001"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "77d03d4f2a46be3e01ba1920552cd698"
requested_at: "2026-11-18T22:28:57Z"
stage: "shots"
stage_note: "triage 2026-12-01: a landing or hand spec names it; verify pictures before the user"
---

# MAPEDIT.1001 — why is this rooms edge so square and edgy?

## Request and captured context

```json
{
  "context": {
    "current_room": "115873",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "115873"
  },
  "created_at": "2026-11-18T22:28:57Z",
  "description": "why is this rooms edge so square and edgy?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "77d03d4f2a46be3e01ba1920552cd698",
  "rooms": [
    {
      "authored": {
        "centre": [
          500,
          -190
        ],
        "frame": "space:dol-guldur",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:dol-guldur",
        "position": [
          500,
          -190,
          0
        ]
      },
      "key": "mume:5772755",
      "map_id": "115873",
      "mmapper_cell": [
        499,
        -196,
        0
      ],
      "name": "Flooded Tunnel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T22:29:02.469Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
