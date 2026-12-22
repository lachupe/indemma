---
id: "MAPEDIT.336"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5617067477b1b7df4db82ab618578100"
requested_at: "2026-11-07T00:09:50Z"
closed: "2026-11-15"
---

# MAPEDIT.336 — put this room right to the north of its souther one and place it in the same instance as the rest

## Request and captured context

```json
{
  "context": {
    "current_room": "110063",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110063"
  },
  "created_at": "2026-11-07T00:09:50Z",
  "description": "put this room right to the north of its souther one and place it in the same instance as the rest",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5617067477b1b7df4db82ab618578100",
  "rooms": [
    {
      "authored": {
        "centre": [
          186,
          -129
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
          186,
          -129,
          1.26868212223053
        ]
      },
      "key": "fp:ccc33e1c75a7",
      "map_id": "110063",
      "mmapper_cell": [
        186,
        -129,
        0
      ],
      "name": "In the Well"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:09:55.339Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): In the Well one cell north of the Hatch (110062), in the Catacombs instance. Undo: drop the line in its spec. Visual acceptance: pending.

## Related

Sent through the share Worker (FEAT.125).

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
