---
id: "MAPEDIT.878"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ca603afa68dda36b21eb5da034d4d71e"
requested_at: "2026-11-16T21:11:23Z"
closed: "2026-11-18"
---

# MAPEDIT.878 — again, house 1n sealed with walls, though its a model, house E S also sealed with walls, thought it 

## Request and captured context

```json
{
  "context": {
    "current_room": "17234",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17234"
  },
  "created_at": "2026-11-16T21:11:23Z",
  "description": "again, house 1n sealed with walls, though its a model, house E S also sealed with walls, thought it s a model",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ca603afa68dda36b21eb5da034d4d71e",
  "rooms": [
    {
      "authored": {
        "centre": [
          184,
          -61
        ],
        "frame": "space:village-square-of-dwaling",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:village-square-of-dwaling",
        "position": [
          184,
          -61,
          0
        ]
      },
      "key": "mume:1965948",
      "map_id": "17234",
      "mmapper_cell": [
        184,
        -61,
        0
      ],
      "name": "Village Square of Dwaling"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:11:29.143Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17, mapedit/batch-875): House 1n (Bakery 17239): given its own house_model Hobbit_Small_Hole_A.glb so the side bake treats it as a building model and lays no walls round it (spec hand_20261116_dwaling.json). House E S (Rael's Alcove 114952, a legend home): LegendHouse.build() no longer lays kit walls round a legend home drawn as a whole house model (legend_house.gd). Undo: drop the spec's line. Not seen on a picture: preview bakes were forbidden on 2026-11-17 (the user: "I will test later"); the user tests after the landing. Batch: mapedit/batch-875.
