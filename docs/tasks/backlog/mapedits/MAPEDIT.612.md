---
id: "MAPEDIT.612"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c3cbc07cce919e66bafb7989069e5d75"
requested_at: "2026-11-13T19:18:48Z"
closed: "2026-11-14"
---

# MAPEDIT.612 — also missing walls, south and west

## Request and captured context

```json
{
  "context": {
    "current_room": "102593",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "102593"
  },
  "created_at": "2026-11-13T19:18:48Z",
  "description": "also missing walls, south and west",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c3cbc07cce919e66bafb7989069e5d75",
  "rooms": [
    {
      "authored": {
        "centre": [
          216.25,
          -4.75
        ],
        "frame": "space:fornost-erain",
        "size": [
          0.5,
          0.5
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
      "key": "fp:54c1606e3164",
      "map_id": "102593",
      "mmapper_cell": [
        215,
        -1,
        0
      ],
      "name": "Pile of Rubble"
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

Outcome 2026-11-14 (batch 7-9, branch mapedit/batch7-9): Pile of Rubble 102593's south and west sides (no way out) are closed by the town's stone wall (boundaries stone; spec hand_20261114_fornost_ruins.json); they had no border at all. Decided by Fable, 2026-11-14: stone for the rubble lot. Undo: drop the spec's 102593 line. Visual acceptance: pending.
