---
id: "MAPEDIT.408"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "de4c347b084034c84b5f33ebd29652f7"
requested_at: "2026-11-07T01:13:10Z"
closed: "2026-11-15"
---

# MAPEDIT.408 — this room got to be higher

## Request and captured context

```json
{
  "context": {
    "current_room": "11466",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11466"
  },
  "created_at": "2026-11-07T01:13:10Z",
  "description": "this room got to be higher",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "de4c347b084034c84b5f33ebd29652f7",
  "rooms": [
    {
      "authored": {
        "centre": [
          236,
          -170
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
          236,
          -170,
          -0.470872968435287
        ]
      },
      "key": "mume:16283149",
      "map_id": "11466",
      "mmapper_cell": [
        236,
        -170,
        0
      ],
      "name": "On the Castle Battlements"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:51:22.256Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): On the Castle Battlements one storey up; its west arrow to 11465 is gone. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
