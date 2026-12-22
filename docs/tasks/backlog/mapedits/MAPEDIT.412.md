---
id: "MAPEDIT.412"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8ebf449e839abb65cc0fe71e5e1e0b0f"
requested_at: "2026-11-07T01:16:41Z"
closed: "2026-11-15"
---

# MAPEDIT.412 — two rooms W and W N got to be a house, representing an instance, or may be a small village with 3 en

## Request and captured context

```json
{
  "context": {
    "current_room": "11964",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11964"
  },
  "created_at": "2026-11-07T01:16:41Z",
  "description": "two rooms W and W N got to be a house, representing an instance, or may be a small village with 3 entrances",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8ebf449e839abb65cc0fe71e5e1e0b0f",
  "rooms": [
    {
      "authored": {
        "centre": [
          238,
          -161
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
          238,
          -161,
          0.91159987449646
        ]
      },
      "key": "mume:15112848",
      "map_id": "11964",
      "mmapper_cell": [
        238,
        -161,
        0
      ],
      "name": "Trail by the Stables"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:34:06.768Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): Jasper's Tavern with the stables is one instance with a second way in west from Trail by the Stables; village model wanted. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
