---
id: "MAPEDIT.604"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ad2ece6c35a193b7061ce8aefcd5a908"
requested_at: "2026-11-13T19:07:54Z"
closed: "2026-11-14"
---

# MAPEDIT.604 — easy solution to the miniature problem and western wall - move this room 1n, where it belongs

## Request and captured context

```json
{
  "context": {
    "current_room": "3856",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3856"
  },
  "created_at": "2026-11-13T19:07:54Z",
  "description": "easy solution to the miniature problem and western wall - move this room 1n, where it belongs",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ad2ece6c35a193b7061ce8aefcd5a908",
  "rooms": [
    {
      "authored": {
        "centre": [
          218.0,
          -13.0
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
          218.0,
          -13.0,
          0.0
        ]
      },
      "key": "mume:677927",
      "map_id": "3856",
      "mmapper_cell": [
        218,
        -13,
        0
      ],
      "name": "The Exercise Yard"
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

Fixed. The Exercise Yard 3856 one cell north to 218,-12 (an empty cell on the grid), south of Animal's Court (its way north) and west of the Entrance Hall (its way east, now in the south half of 219,-12, MAPEDIT.609); Animal's Court 3857 back to its own one cell 218,-11 (tools/place_by_hand/fornost.json: its line no longer grows it south over 218,-12). The yard's line is in tools/place_by_hand/fornost_hand_20261114.json. Undo: drop the yard's line from the spec and put back the Animal's Court line of fornost.json as it stands at 6c7597a19. Visual acceptance: pending (no captures taken; the preview bake checked the hand lines hold).
