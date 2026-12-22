---
id: "MAPEDIT.648"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1c9da9d0e32fae02cb8d683d4c8cd7b2"
requested_at: "2026-11-13T20:41:23Z"
closed: "2026-11-14"
---

# MAPEDIT.648 — this room is lowland, next to marsh

## Request and captured context

```json
{
  "context": {
    "current_room": "3488",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3488"
  },
  "created_at": "2026-11-13T20:41:23Z",
  "description": "this room is lowland, next to marsh",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1c9da9d0e32fae02cb8d683d4c8cd7b2",
  "rooms": [
    {
      "authored": {
        "centre": [
          226.0,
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
          226.0,
          -65.0,
          0.95363450050354
        ]
      },
      "key": "mume:15459524",
      "map_id": "3488",
      "mmapper_cell": [
        226,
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

Fixed (heights). HS.649 (Trail along the Marsh 3488 level with 3489 north of it, 9.0 today) and HS.650 (3488 level with 3487, 0.6): the trail by the marsh is lowland; HS.647 and HS.648 put the plateau over 3489 on its north and east (Windswept Plains 4320 and Edge of Scarp 4318, each at least 9, "a steep scarp about thirty feet high"). Undo: drop HS.647-650 from data/overlays/heights_hand.json and bake again. Visual acceptance: pending (no captures taken; heights show after the next bake).
