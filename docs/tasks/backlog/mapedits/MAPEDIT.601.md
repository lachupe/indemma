---
id: "MAPEDIT.601"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "65881f40ff19d9883b0002f1e4eb1c6a"
requested_at: "2026-11-13T19:02:05Z"
closed: "2026-11-14"
---

# MAPEDIT.601 — make this, eastern and western rooms a miniature or squeezed in. and then place this whole rooms whe

## Request and captured context

```json
{
  "context": {
    "current_room": "3769",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3769"
  },
  "created_at": "2026-11-13T19:02:05Z",
  "description": "make this, eastern and western rooms a miniature or squeezed in. and then place this whole rooms where they belong, 1N of southern room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "65881f40ff19d9883b0002f1e4eb1c6a",
  "rooms": [
    {
      "authored": {
        "centre": [
          233.0,
          -5.0
        ],
        "frame": "space:minas-brethil",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:minas-brethil",
        "position": [
          233.0,
          -5.0,
          0.0
        ]
      },
      "key": "mume:4502522",
      "map_id": "3769",
      "mmapper_cell": [
        233,
        -5,
        0
      ],
      "name": "Courtyard"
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

Fixed. In Minas Brethil the Courtyard 3769 is placed where it belongs, 1N of its southern room Inside the Gates 3764: the middle half of 229,-5 (between the War Room 3767 and The Ancient Hallway 3771), the Guard Barracks 3768 (its western room) and the Stables 3770 (its eastern room) squeezed in as the west and east quarters of that cell; The Grand Hall of Red 3773 north of it at 229,-4 (between the Quarters and The Hall of Ancient Tales). MMapper drew the row four cells east, so the way from Inside the Gates jumped five cells; now every way meets (`place_by_hand.py check`). Spec tools/place_by_hand/fornost_hand_20261114.json. Undo: drop the four lines. Visual acceptance: pending (no captures taken; the preview bake checked the hand lines hold).
