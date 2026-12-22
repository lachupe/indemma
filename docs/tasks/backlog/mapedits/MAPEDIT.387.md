---
id: "MAPEDIT.387"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f80029db0793d26c6b1501b1c450f63d"
requested_at: "2026-11-07T00:56:38Z"
closed: "2026-11-15"
---

# MAPEDIT.387 — make this an actual instance and a cottage i guess

## Request and captured context

```json
{
  "context": {
    "current_room": "11009",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11009"
  },
  "created_at": "2026-11-07T00:56:38Z",
  "description": "make this an actual instance and a cottage i guess",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f80029db0793d26c6b1501b1c450f63d",
  "rooms": [
    {
      "authored": {
        "centre": [
          225,
          -149
        ],
        "frame": "space:an-old-farmhouse",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          220,
          -150,
          1.0385434627533
        ]
      },
      "key": "mume:15689175",
      "map_id": "11009",
      "mmapper_cell": [
        225,
        -149,
        0
      ],
      "name": "An Old Farmhouse"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:56:44.135Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): Old Farmhouse an instance (house icon); the cottage model is a wish. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
