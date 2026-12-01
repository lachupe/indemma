---
id: "MAPEDIT.1006"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2e5607fe32e100baa1a1d94aa4a05fbb"
requested_at: "2026-11-18T22:46:37Z"
stage: "shots"
stage_note: "triage 2026-12-01: a landing or hand spec names it; verify pictures before the user"
---

# MAPEDIT.1006 — this place needs reading - what is it outside?

## Request and captured context

```json
{
  "context": {
    "current_room": "114189",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "114189"
  },
  "created_at": "2026-11-18T22:46:37Z",
  "description": "this place needs reading - what is it outside?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2e5607fe32e100baa1a1d94aa4a05fbb",
  "rooms": [
    {
      "authored": {
        "centre": [
          496,
          -128
        ],
        "frame": "space:underground-stream-3",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:underground-stream-3",
        "position": [
          496,
          -128,
          0
        ]
      },
      "key": "mume:908760",
      "map_id": "114189",
      "mmapper_cell": [
        496,
        -128,
        0
      ],
      "name": "Ruined Hall"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T22:46:42.935Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
