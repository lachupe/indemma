---
id: "MAPEDIT.420"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4852b1c701fbb250ee9cfce73305f34c"
requested_at: "2026-11-07T01:25:57Z"
closed: "2026-11-15"
---

# MAPEDIT.420 — you should actually draw a river to the west and east down this bridge as well as bridge 11526 and a

## Request and captured context

```json
{
  "context": {
    "current_room": "11530",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11530"
  },
  "created_at": "2026-11-07T01:25:57Z",
  "description": "you should actually draw a river to the west and east down this bridge as well as bridge 11526 and also the room 2w",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4852b1c701fbb250ee9cfce73305f34c",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
          -192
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
          213,
          -192,
          0
        ]
      },
      "key": "mume:1529262",
      "map_id": "11530",
      "mmapper_cell": [
        213,
        -192,
        0
      ],
      "name": "On the Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:29:23.407Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): done with 425: the river rooms run under the city (storey -1, y=-192) under both bridges. Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
