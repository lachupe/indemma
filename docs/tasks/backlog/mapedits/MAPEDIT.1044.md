---
id: "MAPEDIT.1044"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "996aa3f85ebb821fa9d7953007d13497"
requested_at: "2026-11-19T00:09:12Z"
closed: "2026-11-20"
---

# MAPEDIT.1044 — may this room be not in the same instance? Place the rooms next to each other like east & west and u

## Request and captured context

```json
{
  "context": {
    "current_room": "104839",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "104839"
  },
  "created_at": "2026-11-19T00:09:12Z",
  "description": "may this room be not in the same instance? Place the rooms next to each other like east & west and up down next to each other",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "996aa3f85ebb821fa9d7953007d13497",
  "rooms": [
    {
      "authored": {
        "centre": [
          504,
          -88
        ],
        "frame": "space:narrow-tunnel-3",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:narrow-tunnel-3",
        "position": [
          504,
          -88,
          -1
        ]
      },
      "key": "mume:2613145",
      "map_id": "104839",
      "mmapper_cell": [
        505,
        -88,
        0
      ],
      "name": "Underground Tunnel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:09:17.196Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Read: the five rooms of the Narrow Tunnel stay one instance (space:narrow-tunnel-3). In it Deep inside the Ground 104838, Rocky Cave 104837 and End of a Rocky Cavern 104836 stand in a row east of Narrow Tunnel 104840 (504-507,-88; the rule had put them a cell north), and Underground Tunnel 104839, which is down from both 104840 and 104838, is a storey under both, two cells wide. Spec tools/place_by_hand/hand_20261119_mirkwood_west.json. Undo: drop the four MAPEDIT.1044 room lines. Visual acceptance: pending.
