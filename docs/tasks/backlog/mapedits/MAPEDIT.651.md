---
id: "MAPEDIT.651"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e41b9c5777e9efd5455a241204471187"
requested_at: "2026-11-13T20:42:22Z"
closed: "2026-11-14"
---

# MAPEDIT.651 — plateu is N and E, this is lowland, plateu is high

## Request and captured context

```json
{
  "context": {
    "current_room": "3483",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3483"
  },
  "created_at": "2026-11-13T20:42:22Z",
  "description": "plateu is N and E, this is lowland, plateu is high",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e41b9c5777e9efd5455a241204471187",
  "rooms": [
    {
      "authored": {
        "centre": [
          230.0,
          -66.0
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
          230.0,
          -66.0,
          1.05893337726593
        ]
      },
      "key": "mume:4084089",
      "map_id": "3483",
      "mmapper_cell": [
        230,
        -66,
        0
      ],
      "name": "Narrow Trail"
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

## Outcome 2026-11-14 (batch 3 Midgewaters, branch mapedit/batch3-midgewater)

Fixed (heights). Plateau N and E high: HS.655 (High Point 4314 north of Narrow Trail 3483 at least 16, "up to sixty feet high in places") and HS.656 (Top of Scarp 4312 east of it at least 6, "around twenty feet"). This room lowland: HS.657 (3483 level with Narrow Trail 3482 south of it; 3483 stood 4.9 today, 3482 2.6). What stays FIX.499's (a cliff or scarp the words name drawn as a face, and the panel's Drawn line claiming only what is drawn): the class fix, not hand data. HS.665: 3483 at least 0.25 over Bend in the Trail 3485, the trail climbing gently east. Undo: drop HS.655-657 and HS.665 from data/overlays/heights_hand.json and bake again. Visual acceptance: pending (no captures taken; heights show after the next bake).
