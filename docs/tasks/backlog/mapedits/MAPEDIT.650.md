---
id: "MAPEDIT.650"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "232edb4076eba10f07debd0dc56381ee"
requested_at: "2026-11-13T20:42:02Z"
closed: "2026-11-14"
---

# MAPEDIT.650 — lowland, plateu is E and N, highlands

## Request and captured context

```json
{
  "context": {
    "current_room": "3485",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3485"
  },
  "created_at": "2026-11-13T20:42:02Z",
  "description": "lowland, plateu is E and N, highlands",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "232edb4076eba10f07debd0dc56381ee",
  "rooms": [
    {
      "authored": {
        "centre": [
          229.0,
          -65.0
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
          229.0,
          -65.0,
          0.130800992250443
        ]
      },
      "key": "mume:14953475",
      "map_id": "3485",
      "mmapper_cell": [
        229,
        -65,
        0
      ],
      "name": "Bend in the Trail"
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

Fixed (heights). Plateau N and E: HS.653 (Edge of Scarp 4316 north of Bend in the Trail 3485 at least 9, "a small cliff that stands around thirty feet high") and HS.654 (High Point 4314 east of it at least 16, "a sheer cliff about sixty feet"; 16 is the bake's own huge cliff). 3485 stays lowland (0.6). What stays FIX.499's (a cliff or scarp the words name drawn as a face, and the panel's Drawn line claiming only what is drawn): the class fix, not hand data. HS.664: 3485 at least 2.0 over Mouth of Gully 3486, about 1.7, still a low trail just over the marsh (the preview bake had it at -2.4 and the first landing bake at 0.5, each time a stand ringed by the land round it, which the pit check refuses). Undo: drop HS.653, HS.654 and HS.664 from data/overlays/heights_hand.json and bake again. Visual acceptance: pending (no captures taken; heights show after the next bake).
