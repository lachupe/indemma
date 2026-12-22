---
id: "MAPEDIT.607"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "92dc6b2a65428a5b57e1bdb4295697fd"
requested_at: "2026-11-13T19:13:27Z"
closed: "2026-11-14"
---

# MAPEDIT.607 — this room and all upper rooms need to be moved 1n, and NOT to be a miniature

## Request and captured context

```json
{
  "context": {
    "current_room": "3863",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3863"
  },
  "created_at": "2026-11-13T19:13:27Z",
  "description": "this room and all upper rooms need to be moved 1n, and NOT to be a miniature",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "92dc6b2a65428a5b57e1bdb4295697fd",
  "rooms": [
    {
      "authored": {
        "centre": [
          218.0,
          -14.0
        ],
        "frame": "space:the-staircase",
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
          -14.0,
          0.0
        ]
      },
      "key": "fp:f2f90dda1265",
      "map_id": "3863",
      "mmapper_cell": [
        218,
        -14,
        0
      ],
      "name": "The Staircase"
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

Fixed. The Staircase 3863 and every room up from it one cell north and no miniature: tools/place_by_hand/fornost.json's space:the-staircase is now a group (display group, not miniature); the Staircase at 218,-13, The Staircase 17855 and the Tower at the Gate 17856 over it (storeys 1, 2), Above the Gate of Fornost 17857 at 217,-13 storey 1 (over Under the Wall, between the Gates 3855), A Holy Chapel 17858, the Dimly-lit Sanctuary 17859 and the Tower at the Gate 17860 at 216,-13 storeys 1-3, each straight over the room it is up from (lines in tools/place_by_hand/fornost_hand_20261114.json). The three chapel rooms were rooms of the miniature only, so they are added to space:fornost-erain's rooms in data/overlays/layout_hand.json (editor sadd, note in that entry's evidence). Undo: put back the space as at 6c7597a19 (display miniature), drop the lines and the three rooms from Fornost Erain's `rooms`. Visual acceptance: pending (no captures taken; the preview bake checked the hand lines hold).
