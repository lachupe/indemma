---
id: "MAPEDIT.1060"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3b36048af9e72d8ad43826a087721067"
requested_at: "2026-11-19T00:33:01Z"
closed: "2026-11-20"
---

# MAPEDIT.1060 — this is an instance all rooms E, E S etc

## Request and captured context

```json
{
  "context": {
    "current_room": "106800",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "106800"
  },
  "created_at": "2026-11-19T00:33:01Z",
  "description": "this is an instance all rooms E, E S etc",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3b36048af9e72d8ad43826a087721067",
  "rooms": [
    {
      "authored": {
        "centre": [
          551,
          -87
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
          551,
          -87,
          1.5208899974823
        ]
      },
      "key": "mume:13075424",
      "map_id": "106800",
      "mmapper_cell": [
        551,
        -87,
        0
      ],
      "name": "Tangled Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:33:06.361Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The six rooms behind the hidden door east of Abundant Undergrowth 106793 form one instance (space:tangled-forest): Tangled Forest 106800, 106801 (E), Unstable Ground-level Boughs 106802 (E E), Tangled Forest 106805 (S) and 106803 (E S), and Bottom of a Tree-covered Slope 106804, down from 106803. It is entered by that door; its icon stands in the free cell east of 106793. Spec tools/place_by_hand/hand_20261119_mirkwood_tangle.json. Undo: drop the tangled-forest line. Visual acceptance: pending.
