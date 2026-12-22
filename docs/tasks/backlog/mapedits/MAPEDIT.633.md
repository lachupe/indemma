---
id: "MAPEDIT.633"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b4629c3b97c9ef7d986886e7c065ee18"
requested_at: "2026-11-13T20:02:19Z"
closed: "2026-11-14"
---

# MAPEDIT.633 — move this room one east and link it with the D room via sort of diagonal up/down

## Request and captured context

```json
{
  "context": {
    "current_room": "117965",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117965"
  },
  "created_at": "2026-11-13T20:02:19Z",
  "description": "move this room one east and link it with the D room via sort of diagonal up/down",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b4629c3b97c9ef7d986886e7c065ee18",
  "rooms": [
    {
      "authored": {
        "centre": [
          225.0,
          -55.0
        ],
        "frame": "space:cool-cellar",
        "size": [
          1.0,
          1.0
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:intersection-between-fields",
        "position": [
          225.0,
          -55.0,
          1.0
        ]
      },
      "key": "fp:f9df5fa5f116",
      "map_id": "117965",
      "mmapper_cell": [
        226,
        -55,
        0
      ],
      "name": "Main Room of a Farm House"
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

Main Room of a Farm House 117965 one cell east, on its grid cell (226,-55) north of the Verdant Herb Garden 117962, whose door it meets; the Cool Cellar 117966 a storey under it, its middle at (225.5,-55), half under the main room, so the stair down is a diagonal; both rooms joined the farm's instance at full size (the rules' miniature space:cool-cellar rejected). Undo: drop the 117965 and 117966 lines, the space:cool-cellar entry and the add of space:intersection-between-fields from tools/place_by_hand/hand_20261114_fornost_road.json (spec hand-20261114-fornost-road), apply it again. Visual acceptance: pending.
