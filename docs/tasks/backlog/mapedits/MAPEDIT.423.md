---
id: "MAPEDIT.423"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6051893a726cce448ab19e028bfad443"
requested_at: "2026-11-07T01:30:56Z"
closed: "2026-11-15"
---

# MAPEDIT.423 — move this room 1east, no need to make it a miniature

## Request and captured context

```json
{
  "context": {
    "current_room": "11493",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11493"
  },
  "created_at": "2026-11-07T01:30:56Z",
  "description": "move this room 1east, no need to make it a miniature",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6051893a726cce448ab19e028bfad443",
  "rooms": [
    {
      "authored": {
        "centre": [
          217,
          -190
        ],
        "frame": "space:the-old-tower-street",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          216,
          -190,
          0
        ]
      },
      "key": "mume:3370452",
      "map_id": "11493",
      "mmapper_cell": [
        217,
        -190,
        0
      ],
      "name": "The Illusionist's House"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:31:02.034Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): spec tharbad.json: 11493 at 217,-190, a normal city room. Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
