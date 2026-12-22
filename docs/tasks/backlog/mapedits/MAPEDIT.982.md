---
id: "MAPEDIT.982"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c89dcc1567219d4ef6230511741bba4b"
requested_at: "2026-11-18T21:21:17Z"
closed: "2026-12-12"
---

# MAPEDIT.982 — the entrance to the east is bigger the the door leaf. I mean the black opening behind the doorleaf

## Request and captured context

```json
{
  "context": {
    "current_room": "15868",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15868"
  },
  "created_at": "2026-11-18T21:21:17Z",
  "description": "the entrance to the east is bigger the the door leaf. I mean the black opening behind the doorleaf",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c89dcc1567219d4ef6230511741bba4b",
  "rooms": [
    {
      "authored": {
        "centre": [
          369,
          -96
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
          369,
          -96,
          1.90726900100708
        ]
      },
      "key": "mume:12409381",
      "map_id": "15868",
      "mmapper_cell": [
        369,
        -96,
        0
      ],
      "name": "Dark Rock Wall"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T21:21:23.023Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Track: FEAT.272 (ways up and down, 2026-11-29) and FIX.715 (exit openings are not plain black)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
