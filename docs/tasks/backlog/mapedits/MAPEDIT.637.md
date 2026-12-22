---
id: "MAPEDIT.637"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a97e7f9ceb251fbfd4dd0ed999b11b5a"
requested_at: "2026-11-13T20:08:00Z"
closed: "2026-11-14"
---

# MAPEDIT.637 — this should be an instance really, this and 1u

## Request and captured context

```json
{
  "context": {
    "current_room": "117524",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117524"
  },
  "created_at": "2026-11-13T20:08:00Z",
  "description": "this should be an instance really, this and 1u",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a97e7f9ceb251fbfd4dd0ed999b11b5a",
  "rooms": [
    {
      "authored": {
        "centre": [
          202.0,
          -73.0
        ],
        "frame": "space:old-druid-s-house",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          204.0,
          -74.0,
          1.10156524181366
        ]
      },
      "key": "mume:14063031",
      "map_id": "117524",
      "mmapper_cell": [
        202,
        -73,
        0
      ],
      "name": "Old Druid's House"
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

## Outcome 2026-11-14 (batch 2 Road to Fornost, branch mapedit/batch2-fornost-road)

The Old Druid's House 117524 and the Library 117525 up from it are an instance, not a miniature. Undo: drop the space entry space:old-druid-s-house from tools/place_by_hand/hand_20261114_fornost_road.json (spec hand-20261114-fornost-road) and apply it again. Visual acceptance: pending.
