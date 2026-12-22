---
id: "MAPEDIT.943"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c5783d6f606fd4b407a16d40fb2400fb"
requested_at: "2026-11-17T20:29:41Z"
closed: "2026-11-20"
---

# MAPEDIT.943 — i guess at least scale down the size of the room. or more likely make it an instance with tower icon

## Request and captured context

```json
{
  "context": {
    "current_room": "13663",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13663"
  },
  "created_at": "2026-11-17T20:29:41Z",
  "description": "i guess at least scale down the size of the room. or more likely make it an instance with tower icon below",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c5783d6f606fd4b407a16d40fb2400fb",
  "rooms": [
    {
      "authored": {
        "centre": [
          317,
          -183
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "",
        "position": [
          317,
          -183,
          3.34717392921448
        ]
      },
      "key": "mume:11180868",
      "map_id": "13663",
      "mmapper_cell": [
        310,
        -187,
        0
      ],
      "name": "On Top of a Crumbling Tower"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T20:29:47.131Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): On Top of a Crumbling Tower 13663 is a one-room hand instance space:crumbling-tower-1119, entered up from Below a Crumbling Tower 13065 and drawn there as a tower (0.5 a side), not a room floor over the hill. Spec tools/place_by_hand/hand_20261119_dunland_track.json. Undo: drop the space entry, apply again. Visual acceptance: pending.
