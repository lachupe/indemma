---
id: "MAPEDIT.447"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "374a91c0ce0131d9dfa161480cfbaf55"
requested_at: "2026-11-07T01:56:12Z"
closed: "2026-11-14"
---

# MAPEDIT.447 — this room need to be where its parent rooms are

## Request and captured context

```json
{
  "context": {
    "current_room": "119686",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119686"
  },
  "created_at": "2026-11-07T01:56:12Z",
  "description": "this room need to be where its parent rooms are",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "374a91c0ce0131d9dfa161480cfbaf55",
  "rooms": [
    {
      "authored": {
        "centre": [
          276,
          -169.25
        ],
        "frame": "",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          276,
          -169,
          0.18299999833107
        ]
      },
      "key": "mume:590292",
      "map_id": "119686",
      "mmapper_cell": [
        276,
        -169,
        -1
      ],
      "name": "A Dark Plunge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:57:07.139Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): A Dark Plunge at the Debris Pile's cell (278,-170), one storey down. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
