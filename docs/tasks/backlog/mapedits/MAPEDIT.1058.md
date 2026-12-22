---
id: "MAPEDIT.1058"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "73b750b2cc891dac1e16517ce9749908"
requested_at: "2026-11-19T00:26:37Z"
closed: "2026-12-02"
---

# MAPEDIT.1058 — well, i dont know. This whole place, currently in a miniature or miniatures. Everythins that is not 

## Request and captured context

```json
{
  "context": {
    "current_room": "107039",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "107039"
  },
  "created_at": "2026-11-19T00:26:37Z",
  "description": "well, i dont know. This whole place, currently in a miniature or miniatures. Everythins that is not on the main map and main world, should be placed into one big instance and layed out with care, reading and analysing, real carefully.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "73b750b2cc891dac1e16517ce9749908",
  "rooms": [
    {
      "authored": {
        "centre": [
          524,
          -86
        ],
        "frame": "space:inside-a-dark-trunk",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:inside-a-dark-trunk",
        "position": [
          524,
          -86,
          0
        ]
      },
      "key": "mume:4134274",
      "map_id": "107039",
      "mmapper_cell": [
        532,
        -91,
        0
      ],
      "name": "Dark, Webbed Landing"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:26:43.104Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: done

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Well, this is still
