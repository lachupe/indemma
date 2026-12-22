---
id: "MAPEDIT.433"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "19ee25ffde9f624cd04232d58eb83d83"
requested_at: "2026-11-07T01:43:33Z"
closed: "2026-11-15"
---

# MAPEDIT.433 — this room probably too, just a bit lower, so that the eastern room fits under the bridge and this al

## Request and captured context

```json
{
  "context": {
    "current_room": "11577",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11577"
  },
  "created_at": "2026-11-07T01:43:33Z",
  "description": "this room probably too, just a bit lower, so that the eastern room fits under the bridge and this all looks like a ledge or so",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "19ee25ffde9f624cd04232d58eb83d83",
  "rooms": [
    {
      "authored": {
        "centre": [
          219,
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
          219,
          -199,
          0
        ]
      },
      "key": "mume:9636846",
      "map_id": "11577",
      "mmapper_cell": [
        219,
        -199,
        0
      ],
      "name": "Chapman's Lane"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:43:38.375Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): spec tharbad.json: the ledge a storey lower, 11577 under the inn's row. Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
