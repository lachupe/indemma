---
id: "MAPEDIT.892"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "36c042805a809f428f45852d69dcdd25"
requested_at: "2026-11-16T21:19:31Z"
closed: "2026-11-20"
---

# MAPEDIT.892 — south entrance is broken. A door, then just and only dark circle and then some more space and then t

## Request and captured context

```json
{
  "context": {
    "current_room": "11011",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11011"
  },
  "created_at": "2026-11-16T21:19:31Z",
  "description": "south entrance is broken. A door, then just and only dark circle and then some more space and then the hill",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "36c042805a809f428f45852d69dcdd25",
  "rooms": [
    {
      "authored": {
        "centre": [
          222,
          -151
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
          222,
          -151,
          1.484375
        ]
      },
      "key": "mume:16771223",
      "map_id": "11011",
      "mmapper_cell": [
        222,
        -151,
        0
      ],
      "name": "Among the Hedgerow"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:19:36.739Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
