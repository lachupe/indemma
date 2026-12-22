---
id: "MAPEDIT.660"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "947dd617c66f42b95833aa0a2eda2eae"
requested_at: "2026-11-13T20:50:10Z"
closed: "2026-11-14"
---

# MAPEDIT.660 — this room 1s 2s must be lowered a bit. WEST of all 3 is the higher up plateu. No need to place bould

## Request and captured context

```json
{
  "context": {
    "current_room": "17755",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17755"
  },
  "created_at": "2026-11-13T20:50:10Z",
  "description": "this room 1s 2s must be lowered a bit. WEST of all 3 is the higher up plateu. No need to place boulders, make it terrain",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "947dd617c66f42b95833aa0a2eda2eae",
  "rooms": [
    {
      "authored": {
        "centre": [
          233.0,
          -63.0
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
          233.0,
          -63.0,
          1.32897412776947
        ]
      },
      "key": "fp:7721dd41eb8a",
      "map_id": "17755",
      "mmapper_cell": [
        233,
        -63,
        0
      ],
      "name": "A Scorched Trail"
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

Outcome 2026-11-14 (batch 7-9, branch mapedit/batch7-9): A Scorched Trail 17755, The Lost Trail 17754 and A Lost Trail 17753 lowered about 1.0 under the plateau west of them: HS.667 (High Plains 4325 at least 4.9 over 17755, was 3.86), HS.668 (Bleak Plains 4322 at least 6.4 over 17754, was 5.42), HS.669 (Rocky Outcropping 4321 at least 8.8 over 17753, was 7.83), with the trail falling gently south so the dead end 17755 is no hollow (HS.670 17755 over 17754, HS.671 17754 over 17753, by 0.1). The three west sides are a slope of the land, not hedges or a rock band of boulders (sides_hand.json line mapedit660-lost-trail-plateau, kind slope). Decided by Fable, 2026-11-14: lower about 1.0 (0.5 too little to see, 1.5 a pit). Changes land: the package bake proves it (heights.json statements HS.667-671; check 17755 is no ringed hollow over 2.5). Undo: drop HS.667-671 and the side line, bake again. Visual acceptance: pending.
