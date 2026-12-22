---
id: "MAPEDIT.402"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "243284a3f2f5ba9fdc5727788f7a2e97"
requested_at: "2026-11-07T01:07:45Z"
closed: "2026-11-15"
---

# MAPEDIT.402 — also no exit south. I guess this should be city icon here

## Request and captured context

```json
{
  "context": {
    "current_room": "12063",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12063"
  },
  "created_at": "2026-11-07T01:07:45Z",
  "description": "also no exit south. I guess this should be city icon here",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "243284a3f2f5ba9fdc5727788f7a2e97",
  "rooms": [
    {
      "authored": {
        "centre": [
          248,
          -171
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          248,
          -171,
          0.351350218057632
        ]
      },
      "key": "mume:13105435",
      "map_id": "12063",
      "mmapper_cell": [
        248,
        -171,
        0
      ],
      "name": "On a Path by the Marshes"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:13:42.177Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): as 400. Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
