---
id: "MAPEDIT.396"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "69d35463de9029c3c6f765abdd0fba33"
requested_at: "2026-11-07T01:02:10Z"
closed: "2026-11-15"
---

# MAPEDIT.396 — this one room may be an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "109565",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109565"
  },
  "created_at": "2026-11-07T01:02:10Z",
  "description": "this one room may be an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "69d35463de9029c3c6f765abdd0fba33",
  "rooms": [
    {
      "authored": {
        "centre": [
          248,
          -161
        ],
        "frame": "space:inside-the-tree-trunk",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          248,
          -165,
          1.04619562625885
        ]
      },
      "key": "mume:6789829",
      "map_id": "109565",
      "mmapper_cell": [
        248,
        -162,
        0
      ],
      "name": "Below the Huge Tree"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:17:49.330Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): the tree trunk (109563, 109565) is one instance (see 397). Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
