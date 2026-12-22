---
id: "MAPEDIT.494"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "39add6f25ce09b07f33eaf097802ca79"
requested_at: "2026-11-07T17:30:49Z"
closed: "2026-11-20"
---

# MAPEDIT.494 — move this and eastern room one east

## Request and captured context

```json
{
  "context": {
    "current_room": "11580",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11580"
  },
  "created_at": "2026-11-07T17:30:49Z",
  "description": "move this and eastern room one east",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "39add6f25ce09b07f33eaf097802ca79",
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
        "storey": 1
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          213.0,
          -190.0,
          1.0
        ]
      },
      "key": "mume:12282911",
      "map_id": "11580",
      "mmapper_cell": [
        216,
        -186,
        0
      ],
      "name": "Humble Workshop"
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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already holds, no edit: Humble Workshop 11580 and the Narrow Corridor 11589 east of it stand one east (214 and 215,-190, storey 1) (tharbad.json, MAPEDIT.494 lines). Undo: drop those lines. Visual acceptance: pending.
