---
id: "MAPEDIT.944"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c5f51dbd0d90eb8d1c6889a6b6dd3d9c"
requested_at: "2026-11-17T20:30:55Z"
closed: "2026-11-20"
---

# MAPEDIT.944 — i guess this instance 1s makes this a huge 3 floor building. this is not quite right. its a small st

## Request and captured context

```json
{
  "context": {
    "current_room": "12861",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12861"
  },
  "created_at": "2026-11-17T20:30:55Z",
  "description": "i guess this instance 1s makes this a huge 3 floor building. this is not quite right. its a small stone dwelling, not 3 floor mansion. I guess it can also stay separate from the rest to the south",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c5f51dbd0d90eb8d1c6889a6b6dd3d9c",
  "rooms": [
    {
      "authored": {
        "centre": [
          317,
          -179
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
          317,
          -179,
          1.24320650100708
        ]
      },
      "key": "mume:8914264",
      "map_id": "12861",
      "mmapper_cell": [
        317,
        -179,
        0
      ],
      "name": "Overgrown Track"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T20:31:01.268Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Inside a Small Stone Dwelling 12853 stays its own one-room instance (apart from the camp), drawn as a small hut (0.375 a side) against the south side of Overgrown Track 12861, not the house mark. Spec tools/place_by_hand/hand_20261119_dunland_track.json. Undo: drop the space entry, apply again. Visual acceptance: pending.
