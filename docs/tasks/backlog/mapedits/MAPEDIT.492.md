---
id: "MAPEDIT.492"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5f2c6eb0da24574896245fa8f5ee1f05"
requested_at: "2026-11-07T17:26:45Z"
closed: "2026-11-28"
---

# MAPEDIT.492 — why is a blue sky visible via the hole in the door? This rooms are supposed to be sewers, the underg

## Request and captured context

```json
{
  "context": {
    "current_room": "11707",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11707"
  },
  "created_at": "2026-11-07T17:26:45Z",
  "description": "why is a blue sky visible via the hole in the door? This rooms are supposed to be sewers, the underground. There should be no sky",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5f2c6eb0da24574896245fa8f5ee1f05",
  "rooms": [
    {
      "authored": {
        "centre": [
          224.0,
          -186.0
        ],
        "frame": "space:the-dungeons-of-tharbad",
        "size": [
          1.0,
          1.0
        ],
        "storey": 2
      },
      "display": {
        "frame": "space:the-dungeons-of-tharbad",
        "position": [
          224.0,
          -186.0,
          2.0
        ]
      },
      "key": "mume:730180",
      "map_id": "11707",
      "mmapper_cell": [
        224,
        -183,
        0
      ],
      "name": "The Guild of Assassins"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): already on main: hand_20261107_tharbad_sewers.json lines sky underground for 11704-11707 (11707 included); no new edit.
Capture rooms: 11707
