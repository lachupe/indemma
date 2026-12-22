---
id: "MAPEDIT.1024"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "73fe378d0225d83a06d6cd540ef5eb07"
requested_at: "2026-11-18T23:50:56Z"
closed: "2026-11-20"
---

# MAPEDIT.1024 — instance

## Request and captured context

```json
{
  "context": {
    "current_room": "103784",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "103784"
  },
  "created_at": "2026-11-18T23:50:56Z",
  "description": "instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "73fe378d0225d83a06d6cd540ef5eb07",
  "rooms": [
    {
      "authored": {
        "centre": [
          513,
          -40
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
          513,
          -40,
          3.89945650100708
        ]
      },
      "key": "mume:541274",
      "map_id": "103784",
      "mmapper_cell": [
        513,
        -40,
        -1
      ],
      "name": "A Deep Hole"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:51:02.033Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_beorn_lands.json: A Deep Hole 103784 an instance of one room (space:a-deep-hole), down from Mirky Shadows 9831. Undo: drop the lines. Visual acceptance: pending.
