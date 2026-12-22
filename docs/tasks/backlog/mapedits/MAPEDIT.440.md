---
id: "MAPEDIT.440"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "93e220d27ebc3245a2f3eb78903977c5"
requested_at: "2026-11-07T01:51:16Z"
closed: "2026-11-15"
---

# MAPEDIT.440 — instance

## Request and captured context

```json
{
  "context": {
    "current_room": "12085",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12085"
  },
  "created_at": "2026-11-07T01:51:16Z",
  "description": "instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "93e220d27ebc3245a2f3eb78903977c5",
  "rooms": [
    {
      "authored": {
        "centre": [
          257,
          -185
        ],
        "frame": "space:in-the-corridor",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:in-the-corridor",
        "position": [
          257,
          -185,
          0
        ]
      },
      "key": "mume:16602813",
      "map_id": "12085",
      "mmapper_cell": [
        257,
        -185,
        0
      ],
      "name": "Under the Altar"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:51:22.116Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): Under the Altar corridor (5 rooms) an instance. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
