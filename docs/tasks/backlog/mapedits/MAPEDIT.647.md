---
id: "MAPEDIT.647"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ef8c1b627fc38ee889befc9c0721f57f"
requested_at: "2026-11-13T20:41:08Z"
closed: "2026-11-14"
---

# MAPEDIT.647 — so, north of me is HIGH, this is already LOW, south of this room has NOT CLIFFS, NO HILLS

## Request and captured context

```json
{
  "context": {
    "current_room": "3487",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3487"
  },
  "created_at": "2026-11-13T20:41:08Z",
  "description": "so, north of me is HIGH, this is already LOW, south of this room has NOT CLIFFS, NO HILLS",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ef8c1b627fc38ee889befc9c0721f57f",
  "rooms": [
    {
      "authored": {
        "centre": [
          227.0,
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
          227.0,
          -65.0,
          0.131889015436172
        ]
      },
      "key": "mume:1249719",
      "map_id": "3487",
      "mmapper_cell": [
        227,
        -65,
        0
      ],
      "name": "Trail along the Marsh"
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

Fixed (heights). North of 3487 high: HS.646 (Edge of Scarp 4318 at least 9, the "around thirty feet" of its words, over Trail along the Marsh 3487). This room low: HS.650 (3487 level with Trail along the Marsh 3488 west of it, which stood 4.4 today, and 3488 with 3489, HS.649, which stood 9.0): the trail is one low level along the marsh. South of it (Cattails 4294) the marsh is flat at 0.07 today; with the trail rooms brought down no rise stands south or west of it. If a hill or cliff is still drawn south after the bake, that is a renderer matter to file. Undo: drop HS.646 and HS.650 from data/overlays/heights_hand.json and bake again. Visual acceptance: pending (no captures taken; heights show after the next bake).
