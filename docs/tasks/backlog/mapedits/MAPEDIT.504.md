---
id: "MAPEDIT.504"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a1ec3e8c396fa6d0daec197fd4b1e039"
requested_at: "2026-11-07T17:39:48Z"
closed: "2026-11-20"
---

# MAPEDIT.504 — previous ticket means this room as base room

## Request and captured context

```json
{
  "context": {
    "current_room": "5158",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5158"
  },
  "created_at": "2026-11-07T17:39:48Z",
  "description": "previous ticket means this room as base room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a1ec3e8c396fa6d0daec197fd4b1e039",
  "rooms": [
    {
      "authored": {
        "centre": [
          280.0,
          -75.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          280.0,
          -75.0,
          1.38162362575531
        ]
      },
      "key": "mume:4188992",
      "map_id": "5158",
      "mmapper_cell": [
        280,
        -75,
        0
      ],
      "name": "Old East Road"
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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already held with MAPEDIT.503 / 689 (spec tools/place_by_hand/hand_20261114_thorny_cavern.json): Old East Road 5158 keeps its place, the culvert is an instance. No edit. Undo: nothing. Visual acceptance: pending.
