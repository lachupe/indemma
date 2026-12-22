---
id: "MAPEDIT.567"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c30c739cfa4df06c4118668d827443bd"
requested_at: "2026-11-11T22:02:29Z"
closed: "2026-11-20"
---

# MAPEDIT.567 — move this room and it's upper room S W. Keep it on the same level, where it is, just place it south 

## Request and captured context

```json
{
  "context": {
    "current_room": "11583",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11583"
  },
  "created_at": "2026-11-11T22:02:29Z",
  "description": "move this room and it's upper room S W. Keep it on the same level, where it is, just place it south west of current location.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c30c739cfa4df06c4118668d827443bd",
  "rooms": [
    {
      "authored": {
        "centre": [
          217.0,
          -188.0
        ],
        "frame": "space:tharbad",
        "size": [
          1.0,
          1.0
        ],
        "storey": 2
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          217.0,
          -188.0,
          2.0
        ]
      },
      "key": "fp:69525991e222",
      "map_id": "11583",
      "mmapper_cell": [
        217,
        -184,
        0
      ],
      "name": "On the Roofs"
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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): On the Roofs 11583 and its upper room On the Tower-Roof 11586 stand one south-west of 217,-188, on their storeys (216,-189, storeys 2 and 3), straight over the Old Tower Street 11528 (its way down) and east of Atop the Roof 11582; the three Off the Tower-roof rooms round 11586 (11585 west, 11587 east, 11588 north) move with it so their ways still meet. This also stands for MAPEDIT.821's "back to its neighbours" after 566 (hand_20261119_tharbad.json). Unsure: the tower roof no longer stands over the Old Tower miniature (217,-188); the user's words asked for the move. Undo: drop those five lines and apply. Visual acceptance: pending.
