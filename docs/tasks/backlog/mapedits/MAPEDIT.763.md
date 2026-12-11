---
id: "MAPEDIT.763"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b3dad319f5ba9cb7224db474a07ae12a"
requested_at: "2026-11-14T18:29:53Z"
---

# MAPEDIT.763 — this room has WALL to the east. Why? Why wall?

## Request and captured context

```json
{
  "context": {
    "current_room": "14720",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14720"
  },
  "created_at": "2026-11-14T18:29:53Z",
  "description": "this room has WALL to the east. Why? Why wall?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b3dad319f5ba9cb7224db474a07ae12a",
  "rooms": [
    {
      "authored": {
        "centre": [
          349,
          -160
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
          349,
          -160,
          5.60801649093628
        ]
      },
      "key": "mume:15679114",
      "map_id": "14720",
      "mmapper_cell": [
        349,
        -160,
        0
      ],
      "name": "Crevice in the Rock"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T18:29:59.282Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): needs the user: 14720 (Crevice in the Rock) is an instance walled by its own rock on all sides (the crevice is three feet wide, an overhang); the east side reads as that rock wall. Should the east be open rock, a cliff or something else?

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: keep open as is; no direction beyond the request itself yet.
