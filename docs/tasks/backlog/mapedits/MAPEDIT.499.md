---
id: "MAPEDIT.499"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "256f67b55f881abda474c1649c6c3383"
requested_at: "2026-11-07T17:34:22Z"
closed: "2026-11-20"
---

# MAPEDIT.499 — it might make sense to extend the bridge one more north, make the bridge span 2 rooms

## Request and captured context

```json
{
  "context": {
    "current_room": "11526",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11526"
  },
  "created_at": "2026-11-07T17:34:22Z",
  "description": "it might make sense to extend the bridge one more north, make the bridge span 2 rooms",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "256f67b55f881abda474c1649c6c3383",
  "rooms": [
    {
      "authored": {
        "centre": [
          216.0,
          -192.0
        ],
        "frame": "space:tharbad",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          216.0,
          -192.0,
          0.0
        ]
      },
      "key": "mume:1395213",
      "map_id": "11526",
      "mmapper_cell": [
        216,
        -192,
        0
      ],
      "name": "A Small Bridge"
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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already holds, no edit: A Small Bridge 11526 spans two cells (216,-192.5 to -190.5) (tharbad.json MAPEDIT.499 line). Undo: drop that line. Visual acceptance: pending.
