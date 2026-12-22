---
id: "MAPEDIT.613"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "96a226225abccd2f8d7995df60529916"
requested_at: "2026-11-13T19:19:06Z"
closed: "2026-11-14"
---

# MAPEDIT.613 — walls missing, N E S

## Request and captured context

```json
{
  "context": {
    "current_room": "102571",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "102571"
  },
  "created_at": "2026-11-13T19:19:06Z",
  "description": "walls missing, N E S",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "96a226225abccd2f8d7995df60529916",
  "rooms": [
    {
      "authored": {
        "centre": [
          215.75,
          -5.0
        ],
        "frame": "space:fornost-erain",
        "size": [
          0.5,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          216.0,
          -5.0,
          0.0
        ]
      },
      "key": "fp:2e88e34eebdf",
      "map_id": "102571",
      "mmapper_cell": [
        214,
        -1,
        0
      ],
      "name": "Old Ruins"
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

Outcome 2026-11-14 (batch 7-9, branch mapedit/batch7-9): Old Ruins 102571's north, east and south sides (only its way west and the hatch down) are closed by the house's ruined wall (boundaries stone, side kind ruin_wall; "Old ruins of a house stand in this rocky lot. The base still seems to be intact"; spec hand_20261114_fornost_ruins.json). Decided by Fable, 2026-11-14: ruin_wall for the ruins. Undo: drop the spec's 102571 line. Visual acceptance: pending.
