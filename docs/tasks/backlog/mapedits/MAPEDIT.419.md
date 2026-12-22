---
id: "MAPEDIT.419"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d0c435464848509d207291f183c83bb6"
requested_at: "2026-11-07T01:25:05Z"
closed: "2026-11-15"
---

# MAPEDIT.419 — i would squeeze this and souther room, and actually make chief home 1 room model and then also move 

## Request and captured context

```json
{
  "context": {
    "current_room": "11518",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11518"
  },
  "created_at": "2026-11-07T01:25:05Z",
  "description": "i would squeeze this and souther room, and actually make chief home 1 room model and then also move this whole city souther block 1n to avoid this jump between 11498 and 11499",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d0c435464848509d207291f183c83bb6",
  "rooms": [
    {
      "authored": {
        "centre": [
          210,
          -195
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
          210,
          -195,
          0
        ]
      },
      "key": "mume:4431368",
      "map_id": "11518",
      "mmapper_cell": [
        210,
        -195,
        0
      ],
      "name": "Shadows' Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:51:22.179Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): spec tharbad.json: south block one north (rooms y<=-196 and 11499), Shadows' Street 11518/11511 and Main Street 11517/11512 squeezed in one cell each; 11498-11499 gap closed. Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
