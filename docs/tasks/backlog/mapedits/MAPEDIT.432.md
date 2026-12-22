---
id: "MAPEDIT.432"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bdfda694187340683c1cc596fa1c6d77"
requested_at: "2026-11-07T01:42:52Z"
closed: "2026-11-15"
---

# MAPEDIT.432 — this room, room 1w and room 2w my be placed below the bridge in the city

## Request and captured context

```json
{
  "context": {
    "current_room": "11574",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11574"
  },
  "created_at": "2026-11-07T01:42:52Z",
  "description": "this room, room 1w and room 2w my be placed below the bridge in the city",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bdfda694187340683c1cc596fa1c6d77",
  "rooms": [
    {
      "authored": {
        "centre": [
          222,
          -199
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          222,
          -199,
          0
        ]
      },
      "key": "mume:14895762",
      "map_id": "11574",
      "mmapper_cell": [
        222,
        -199,
        0
      ],
      "name": "Bottom of Some Stairs"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:47:39.701Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): spec tharbad.json: 11574-11576 on the ledge at y=-191, storey -1. Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
