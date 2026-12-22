---
id: "MAPEDIT.887"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "80bb6c2b85a4afbf19a3047d6af2cc64"
requested_at: "2026-11-16T21:15:43Z"
closed: "2026-11-20"
---

# MAPEDIT.887 — this massive dwarven entrance into the cave does not really fit in shire

## Request and captured context

```json
{
  "context": {
    "current_room": "2718",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2718"
  },
  "created_at": "2026-11-16T21:15:43Z",
  "description": "this massive dwarven entrance into the cave does not really fit in shire",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "80bb6c2b85a4afbf19a3047d6af2cc64",
  "rooms": [
    {
      "authored": {
        "centre": [
          189,
          -67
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
          189,
          -67,
          1.26783287525177
        ]
      },
      "key": "mume:2817864",
      "map_id": "2718",
      "mmapper_cell": [
        189,
        -67,
        0
      ],
      "name": "Grassy Field"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:15:48.472Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-1543.json):

> Not dwarven, but still quite massive and still very thin. the back side of the entrance does not touch the actual wall.
