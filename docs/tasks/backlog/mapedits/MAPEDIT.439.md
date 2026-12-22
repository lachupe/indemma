---
id: "MAPEDIT.439"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "18e88213c131d3481db8032a8ccd7a4f"
requested_at: "2026-11-07T01:49:53Z"
closed: "2026-11-15"
---

# MAPEDIT.439 — this and western room should be placed next to northern rooms, it is one level

## Request and captured context

```json
{
  "context": {
    "current_room": "11636",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11636"
  },
  "created_at": "2026-11-07T01:49:53Z",
  "description": "this and western room should be placed next to northern rooms, it is one level",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "18e88213c131d3481db8032a8ccd7a4f",
  "rooms": [
    {
      "authored": {
        "centre": [
          230.125,
          -188
        ],
        "frame": "space:the-dungeons-of-tharbad",
        "size": [
          0.75,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:the-dungeons-of-tharbad",
        "position": [
          230,
          -188,
          1
        ]
      },
      "key": "mume:2719631",
      "map_id": "11636",
      "mmapper_cell": [
        234,
        -186,
        0
      ],
      "name": "Chamber of the Master Assassin"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:49:58.756Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): spec hand_20261107_tharbad_sewers.json: 11636 at 230,-189 and 74858 at 229,-189, storey 2, beside Before the Double Doors. Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
