---
id: "MAPEDIT.605"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7ae3d81d751671c8451a4339b8b30417"
requested_at: "2026-11-13T19:09:18Z"
closed: "2026-11-14"
---

# MAPEDIT.605 — make this normal room, not miniature.

## Request and captured context

```json
{
  "context": {
    "current_room": "3865",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3865"
  },
  "created_at": "2026-11-13T19:09:18Z",
  "description": "make this normal room, not miniature.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7ae3d81d751671c8451a4339b8b30417",
  "rooms": [
    {
      "authored": {
        "centre": [
          220.0,
          -14.0
        ],
        "frame": "space:the-corridor",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          220.0,
          -13.0,
          0.0
        ]
      },
      "key": "fp:25aa7615243c",
      "map_id": "3865",
      "mmapper_cell": [
        220,
        -14,
        0
      ],
      "name": "Sleeping Room"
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

Fixed. The Sleeping Room 3865 is a normal room, out of the rules' miniature space:the-corridor (rejected, MAPEDIT.609), at 220,-13, one cell east of the Soldiers Quarters, its way west (it was drawn a cell off and its way jumped two cells). Spec tools/place_by_hand/fornost_hand_20261114.json. Undo: drop its line and the rejection. Visual acceptance: pending (no captures taken; the preview bake checked the hand lines hold).
