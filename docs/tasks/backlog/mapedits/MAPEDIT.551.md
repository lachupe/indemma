---
id: "MAPEDIT.551"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5f54aa93eb28d92eb4336a8d110af001"
requested_at: "2026-11-09T23:07:19Z"
closed: "2026-11-14"
---

# MAPEDIT.551 — i assume we need to squeeze this and eastern room together

## Request and captured context

```json
{
  "context": {
    "current_room": "13235",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13235"
  },
  "created_at": "2026-11-09T23:07:19Z",
  "description": "i assume we need to squeeze this and eastern room together",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5f54aa93eb28d92eb4336a8d110af001",
  "rooms": [
    {
      "authored": {
        "centre": [
          341.0,
          -185.0
        ],
        "frame": "space:chieftain-s-quarters",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:chieftain-s-quarters",
        "position": [
          341.0,
          -185.0,
          0.0
        ]
      },
      "key": "mume:8935228",
      "map_id": "13235",
      "mmapper_cell": [
        341,
        -185,
        0
      ],
      "name": "Private Corral"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-10 (batch hand-20261110-dunland-b3, branch mapedit/dunland-village-b3): reading: after MAPEDIT.549 moved the Chieftain's Quarters 13233 one west, the Private Corral 13235 and the Storage Hut 13234 east of it share the corral's cell, half a cell each (corral west half, hut east half); every way meets: Animal Pen 13236 east to the corral, corral east to the hut, hut south to 13233. Undo: drop the two lines from tools/place_by_hand/hand_20261110_dunland_b3.json and apply again. Visual acceptance: pending.
