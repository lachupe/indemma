---
id: "MAPEDIT.435"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2c58724bf234e8ca2f1d908b807fb711"
requested_at: "2026-11-07T01:45:23Z"
closed: "2026-11-15"
---

# MAPEDIT.435 — this room apparently is one east and up, on the tower top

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
  "created_at": "2026-11-07T01:45:23Z",
  "description": "this room apparently is one east and up, on the tower top",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2c58724bf234e8ca2f1d908b807fb711",
  "rooms": [
    {
      "authored": {
        "centre": [
          217,
          -184
        ],
        "frame": "space:the-old-tower-street",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          216,
          -189,
          0.28571429848671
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
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:45:28.779Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): spec tharbad.json: 11583 at 217,-188 storey 2, the tower top. Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
