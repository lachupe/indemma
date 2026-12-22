---
id: "MAPEDIT.428"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "249b4ca08dd0cf8054feda294fa1b201"
requested_at: "2026-11-07T01:39:17Z"
closed: "2026-11-15"
---

# MAPEDIT.428 — actually move this room 1n, and norther room one more north

## Request and captured context

```json
{
  "context": {
    "current_room": "11527",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11527"
  },
  "created_at": "2026-11-07T01:39:17Z",
  "description": "actually move this room 1n, and norther room one more north",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "249b4ca08dd0cf8054feda294fa1b201",
  "rooms": [
    {
      "authored": {
        "centre": [
          216,
          -191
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
          216,
          -191,
          0
        ]
      },
      "key": "mume:11379534",
      "map_id": "11527",
      "mmapper_cell": [
        216,
        -191,
        0
      ],
      "name": "The Old Tower Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:40:17.282Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): spec tharbad.json: 11527 at 216,-190, 11528 at 216,-189; the jump to the bridge 11526 (216,-192) stays one cell. Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
