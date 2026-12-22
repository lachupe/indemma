---
id: "MAPEDIT.649"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5e8d4686c203d17499aeff4e92199d58"
requested_at: "2026-11-13T20:41:45Z"
closed: "2026-11-14"
---

# MAPEDIT.649 — lowland, trail, next to marsh, start of the gully, its lowest point, gully goes north

## Request and captured context

```json
{
  "context": {
    "current_room": "3486",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3486"
  },
  "created_at": "2026-11-13T20:41:45Z",
  "description": "lowland, trail, next to marsh, start of the gully, its lowest point, gully goes north",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5e8d4686c203d17499aeff4e92199d58",
  "rooms": [
    {
      "authored": {
        "centre": [
          228.0,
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
          228.0,
          -65.0,
          0.0156086962670088
        ]
      },
      "key": "mume:1508432",
      "map_id": "3486",
      "mmapper_cell": [
        228,
        -65,
        0
      ],
      "name": "Mouth of Gully"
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

Fixed (heights). Mouth of Gully 3486 stays the lowest point (0.07, the marsh's level); the gully goes north up the scarp: HS.651 (Brush-filled Gully 4317 at least 4.5 over 3486) and HS.652 (Brush-filled Gully 4328 on the plain at least 2 over 4317), the plateau beside it at least 9 over the trail (HS.646, 653). HS.664 keeps the mouth at least 2.0 under Bend in the Trail 3485 and HS.665 the trail east of it over 3485 (the preview bake had sunk 3485 and 3483 under the mouth, a ringed stand the pit check refused). Undo: drop HS.651, HS.652, HS.664 and HS.665 from data/overlays/heights_hand.json and bake again. Visual acceptance: pending (no captures taken; heights show after the next bake).
