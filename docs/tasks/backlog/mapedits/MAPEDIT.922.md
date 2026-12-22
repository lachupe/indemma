---
id: "MAPEDIT.922"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d40cf98d4a5cbae54648c902b1caa9c6"
requested_at: "2026-11-17T14:19:03Z"
closed: "2026-12-12"
---

# MAPEDIT.922 — this room gets an almost full city walls sides. THis is not required and is incorrect. Just place so

## Request and captured context

```json
{
  "context": {
    "current_room": "11603",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11603"
  },
  "created_at": "2026-11-17T14:19:03Z",
  "description": "this room gets an almost full city walls sides. THis is not required and is incorrect. Just place some normal sides south and west. THe city wall to the north shall be taken care of by the city icon. It has walls",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d40cf98d4a5cbae54648c902b1caa9c6",
  "rooms": [
    {
      "authored": {
        "centre": [
          248,
          -174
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
          248,
          -174,
          0.87720787525177
        ]
      },
      "key": "mume:15428556",
      "map_id": "11603",
      "mmapper_cell": [
        248,
        -174,
        0
      ],
      "name": "The North-South Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T14:19:30.808Z"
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
