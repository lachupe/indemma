---
id: "MAPEDIT.1032"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ee7a6c224ff7b18c40315e4d6966ff61"
requested_at: "2026-11-18T23:57:35Z"
closed: "2026-12-12"
---

# MAPEDIT.1032 — yeah, it says a hill!

## Request and captured context

```json
{
  "context": {
    "current_room": "9513",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9513"
  },
  "created_at": "2026-11-18T23:57:35Z",
  "description": "yeah, it says a hill!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ee7a6c224ff7b18c40315e4d6966ff61",
  "rooms": [
    {
      "authored": {
        "centre": [
          500,
          -68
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
          500,
          -68,
          2.46773099899292
        ]
      },
      "key": "mume:3639120",
      "map_id": "9513",
      "mmapper_cell": [
        500,
        -68,
        0
      ],
      "name": "Hill above a Village"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:57:41.145Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
