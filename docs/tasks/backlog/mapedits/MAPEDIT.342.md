---
id: "MAPEDIT.342"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "df41d6d09b3802b7fc504b5a78fe448d"
requested_at: "2026-11-07T00:16:15Z"
closed: "2026-11-15"
---

# MAPEDIT.342 — also part of the instance

## Request and captured context

```json
{
  "context": {
    "current_room": "95233",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "95233"
  },
  "created_at": "2026-11-07T00:16:15Z",
  "description": "also part of the instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "df41d6d09b3802b7fc504b5a78fe448d",
  "rooms": [
    {
      "authored": {
        "centre": [
          191,
          -140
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
          191,
          -140,
          1.04449999332428
        ]
      },
      "key": "mume:7422441",
      "map_id": "95233",
      "mmapper_cell": [
        191,
        -140,
        0
      ],
      "name": "The Underground Beach"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:16:20.890Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): Underground Beach 95233 in the instance. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
