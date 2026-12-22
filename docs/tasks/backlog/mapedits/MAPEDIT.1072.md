---
id: "MAPEDIT.1072"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d3db07aa9f9ab36d1d71c750ee793314"
requested_at: "2026-11-19T01:06:23Z"
closed: "2026-11-20"
---

# MAPEDIT.1072 — both this and lower room -> same instance as 1s

## Request and captured context

```json
{
  "context": {
    "current_room": "112243",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112243"
  },
  "created_at": "2026-11-19T01:06:23Z",
  "description": "both this and lower room -> same instance as 1s",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d3db07aa9f9ab36d1d71c750ee793314",
  "rooms": [
    {
      "authored": {
        "centre": [
          573,
          -91
        ],
        "frame": "space:a-captain-s-corner",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:orkish-outpost",
        "position": [
          573,
          -91,
          0
        ]
      },
      "key": "mume:16741941",
      "map_id": "112243",
      "mmapper_cell": [
        573,
        -91,
        0
      ],
      "name": "A Captain's Corner"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:06:28.572Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The rule's miniature of A Captain's Corner 112243 and the Storage Cave 112482 under it (space:a-captain-s-corner) is turned down. Both are now rooms of the orc outpost's instance, as At the Outpost's Barracks 112241 south of them is. Spec hand_20261119_mirkwood_east.json. Undo: drop the a-captain-s-corner line. Visual acceptance: pending.
