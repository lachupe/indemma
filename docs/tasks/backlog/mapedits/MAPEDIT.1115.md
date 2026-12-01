---
id: "MAPEDIT.1115"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "46797181e88da9e13acdd07a4e185f07"
requested_at: "2026-11-20T00:18:32Z"
stage: "shots"
stage_note: "triage 2026-12-01: a landing or hand spec names it; verify pictures before the user"
---

# MAPEDIT.1115 — and the building takes too little place in the room. You do not understand that you stand at the ent

## Request and captured context

```json
{
  "context": {
    "current_room": "4682",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4682"
  },
  "created_at": "2026-11-20T00:18:32Z",
  "description": "and the building takes too little place in the room. You do not understand that you stand at the entrance. No visible gate on the entrance either. We need better icons",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "46797181e88da9e13acdd07a4e185f07",
  "rooms": [
    {
      "authored": {
        "centre": [
          244,
          -71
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
          244,
          -71,
          1.59731662273407
        ]
      },
      "key": "mume:16672102",
      "map_id": "4682",
      "mmapper_cell": [
        244,
        -71,
        0
      ],
      "name": "Village Entrance"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:18:37.874Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
