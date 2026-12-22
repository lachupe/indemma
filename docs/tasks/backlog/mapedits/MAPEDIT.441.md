---
id: "MAPEDIT.441"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5f3c56dfceec050c2794e8901ee254d7"
requested_at: "2026-11-07T01:51:26Z"
closed: "2026-11-15"
---

# MAPEDIT.441 — instance

## Request and captured context

```json
{
  "context": {
    "current_room": "12543",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12543"
  },
  "created_at": "2026-11-07T01:51:26Z",
  "description": "instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5f3c56dfceec050c2794e8901ee254d7",
  "rooms": [
    {
      "authored": {
        "centre": [
          264,
          -185
        ],
        "frame": "space:underground-lake-2",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:underground-lake-2",
        "position": [
          264,
          -185,
          0
        ]
      },
      "key": "mume:14050101",
      "map_id": "12543",
      "mmapper_cell": [
        264,
        -185,
        0
      ],
      "name": "End of the Wet Tunnel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:52:04.446Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): the underground lake (10 rooms) an instance. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
