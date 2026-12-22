---
id: "MAPEDIT.1030"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bb63d0e4a153806cae1690e96123c9fc"
requested_at: "2026-11-18T23:55:10Z"
closed: "2026-11-20"
---

# MAPEDIT.1030 — place this right above parent room

## Request and captured context

```json
{
  "context": {
    "current_room": "10351",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "10351"
  },
  "created_at": "2026-11-18T23:55:10Z",
  "description": "place this right above parent room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bb63d0e4a153806cae1690e96123c9fc",
  "rooms": [
    {
      "authored": {
        "centre": [
          497,
          -24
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
          497,
          -24,
          2.5220787525177
        ]
      },
      "key": "mume:2394664",
      "map_id": "10351",
      "mmapper_cell": [
        497,
        -24,
        0
      ],
      "name": "On Some Thick Branches in an Oak Tree"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:55:15.578Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_beorn_lands.json: On Some Thick Branches in an Oak Tree 10351 a storey straight over A Small Oak Forest 10248. Undo: drop the line. Visual acceptance: pending.
