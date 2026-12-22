---
id: "MAPEDIT.521"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1424a947614f77dc750c5a6ab209fb7a"
requested_at: "2026-11-07T17:52:00Z"
closed: "2026-11-14"
---

# MAPEDIT.521 — this room is to half covered by the village icon, which is not correct

## Request and captured context

```json
{
  "context": {
    "current_room": "120455",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120455"
  },
  "created_at": "2026-11-07T17:52:00Z",
  "description": "this room is to half covered by the village icon, which is not correct",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1424a947614f77dc750c5a6ab209fb7a",
  "rooms": [
    {
      "authored": {
        "centre": [
          210.0,
          -102.0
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
          210.0,
          -102.0,
          3.37126350402832
        ]
      },
      "key": "mume:10373062",
      "map_id": "120455",
      "mmapper_cell": [
        210,
        -102,
        0
      ],
      "name": "Sloping Hills"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A follow-up 2026-11-07, the small village model now stands inside Secluded Hills 120663's south half (1.2 by 0.7 cells), clear of Sloping Hills 120455. Undo: drop the portal's at and size lines. Spec tools/place_by_hand/hand_20261107_greenway.json. Visual acceptance: pending the user's look.
