---
id: "MAPEDIT.404"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8ec599ae7af4bd94c3daadf743a22cac"
requested_at: "2026-11-07T01:10:03Z"
closed: "2026-11-15"
---

# MAPEDIT.404 — this and eastn rooms should be instance

## Request and captured context

```json
{
  "context": {
    "current_room": "12036",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12036"
  },
  "created_at": "2026-11-07T01:10:03Z",
  "description": "this and eastn rooms should be instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8ec599ae7af4bd94c3daadf743a22cac",
  "rooms": [
    {
      "authored": {
        "centre": [
          240,
          -172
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
          240,
          -172,
          0.099565215408802
        ]
      },
      "key": "mume:2962725",
      "map_id": "12036",
      "mmapper_cell": [
        240,
        -172,
        0
      ],
      "name": "Deep in the Murky Waters"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:36:13.736Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): Deep in the Murky Waters and Inside the Dam an instance, entered down from A Wide Pool. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
