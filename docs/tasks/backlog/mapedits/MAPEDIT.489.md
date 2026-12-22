---
id: "MAPEDIT.489"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "72dade347ecf3d4203700355ad9e8fd6"
requested_at: "2026-11-07T17:24:29Z"
closed: "2026-11-20"
---

# MAPEDIT.489 — this room may be normal sized

## Request and captured context

```json
{
  "context": {
    "current_room": "11674",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11674"
  },
  "created_at": "2026-11-07T17:24:29Z",
  "description": "this room may be normal sized",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "72dade347ecf3d4203700355ad9e8fd6",
  "rooms": [
    {
      "authored": {
        "centre": [
          228.875,
          -188.0
        ],
        "frame": "space:the-dungeons-of-tharbad",
        "size": [
          0.75,
          1.0
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:the-dungeons-of-tharbad",
        "position": [
          229.0,
          -188.0,
          1.0
        ]
      },
      "key": "mume:4366705",
      "map_id": "11674",
      "mmapper_cell": [
        224,
        -188,
        0
      ],
      "name": "An Ascending Passage"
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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already holds, no edit: An Ascending Passage 11674 is a full cell (1 x 1) at 229,-188 storey 1 of the sewers (hand_20261107_tharbad_sewers.json, MAPEDIT.489 line). Undo: drop that line. Visual acceptance: pending.
