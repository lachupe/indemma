---
id: "MAPEDIT.1127"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1b22a9f6371b2ec9e9e5c362e0c35ca0"
requested_at: "2026-11-20T00:35:39Z"
closed: "2026-12-12"
---

# MAPEDIT.1127 — again, white rocks block the exit west

## Request and captured context

```json
{
  "context": {
    "current_room": "13752",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13752"
  },
  "created_at": "2026-11-20T00:35:39Z",
  "description": "again, white rocks block the exit west",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1b22a9f6371b2ec9e9e5c362e0c35ca0",
  "rooms": [
    {
      "authored": {
        "centre": [
          339,
          -202
        ],
        "frame": "space:deep-corridor-within-the-mine",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:deep-corridor-within-the-mine",
        "position": [
          339,
          -202,
          0
        ]
      },
      "key": "mume:11712311",
      "map_id": "13752",
      "mmapper_cell": [
        339,
        -201,
        0
      ],
      "name": "A Dusty Mine Entrance"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:35:56.040Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Class

Linked 2026-11-21 (coordinator): white rocks block an exit / do not read as one: the class is FIX.568; fixed with it.

## Root cause (2026-12-02)

Covered by FIX.794 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
