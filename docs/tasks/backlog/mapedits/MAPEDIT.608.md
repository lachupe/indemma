---
id: "MAPEDIT.608"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "887928e21901413a6af5979778089f8f"
requested_at: "2026-11-13T19:14:01Z"
closed: "2026-11-14"
---

# MAPEDIT.608 — this room may be normal size, eastern room also, normal and 1e.

## Request and captured context

```json
{
  "context": {
    "current_room": "3864",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3864"
  },
  "created_at": "2026-11-13T19:14:01Z",
  "description": "this room may be normal size, eastern room also, normal and 1e.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "887928e21901413a6af5979778089f8f",
  "rooms": [
    {
      "authored": {
        "centre": [
          219.0,
          -14.0
        ],
        "frame": "space:fornost-erain",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          219.0,
          -14.0,
          0.0
        ]
      },
      "key": "mume:13687411",
      "map_id": "3864",
      "mmapper_cell": [
        219,
        -14,
        0
      ],
      "name": "The Soldiers Quarters"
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

## Outcome 2026-11-14 (batch 1 Fornost, branch mapedit/batch1-fornost)

Fixed. The Soldiers Quarters 3864 a normal room at 219,-13 (one cell north with the stair, MAPEDIT.607), south of the Entrance Hall (its way north no longer jumps), east of the Staircase; the Sleeping Room 3865 normal and 1e of it at 220,-13 (MAPEDIT.605). Spec tools/place_by_hand/fornost_hand_20261114.json. Undo: drop the lines. Visual acceptance: pending (no captures taken; the preview bake checked the hand lines hold).
