---
id: "MAPEDIT.339"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "58ff8f68cc2dc0e6d6fa1257e53f25b7"
requested_at: "2026-11-07T00:14:11Z"
closed: "2026-11-15"
---

# MAPEDIT.339 — this is still part of the same instance

## Request and captured context

```json
{
  "context": {
    "current_room": "17523",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17523"
  },
  "created_at": "2026-11-07T00:14:11Z",
  "description": "this is still part of the same instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "58ff8f68cc2dc0e6d6fa1257e53f25b7",
  "rooms": [
    {
      "authored": {
        "centre": [
          188,
          -142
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
          188,
          -142,
          1.06657612323761
        ]
      },
      "key": "mume:4423862",
      "map_id": "17523",
      "mmapper_cell": [
        188,
        -142,
        0
      ],
      "name": "The Pillar Room"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:14:17.231Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): Pillar Room in the instance. Undo: drop the line in its spec. Visual acceptance: pending.

## Related

Sent through the share Worker (FEAT.125).

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
