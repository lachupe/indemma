---
id: "MAPEDIT.566"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "101b52c414569c086605b8011ce98d2b"
requested_at: "2026-11-11T22:00:40Z"
closed: "2026-11-20"
---

# MAPEDIT.566 — move this 4 rooms (11581, 11582, 11584, 11579) all together one east

## Request and captured context

```json
{
  "context": {
    "current_room": "11579",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11579"
  },
  "created_at": "2026-11-11T22:00:40Z",
  "description": "move this 4 rooms (11581, 11582, 11584, 11579) all together one east",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "101b52c414569c086605b8011ce98d2b",
  "rooms": [
    {
      "authored": {
        "centre": [
          213.0,
          -190.0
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
          213.0,
          -190.0,
          2.0
        ]
      },
      "key": "mume:3638762",
      "map_id": "11579",
      "mmapper_cell": [
        215,
        -185,
        0
      ],
      "name": "On the Rooftop"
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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): High above the City 11581, Atop the Roof 11582, Upon the Rooftops 11584 and On the Rooftop 11579 stand one east together (214-215,-189/-190, storey 2): now 11581's ways north (11541) and west (11539), 11582's north (11542) and 11579's down (11578) come out at their rooms (tools/place_by_hand/hand_20261119_tharbad.json). Undo: drop those four lines and apply. Visual acceptance: pending.
