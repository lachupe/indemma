---
id: "MAPEDIT.800"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3a6ed20d0638f330b3b82fd77c77dfe1"
requested_at: "2026-11-15T00:05:14Z"
closed: "2026-11-15"
---

# MAPEDIT.800 — why is there an archway without walls to the west

## Request and captured context

```json
{
  "context": {
    "current_room": "66",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "66"
  },
  "created_at": "2026-11-15T00:05:14Z",
  "description": "why is there an archway without walls to the west",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3a6ed20d0638f330b3b82fd77c77dfe1",
  "rooms": [
    {
      "authored": {
        "centre": [
          24,
          -40
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          24,
          -40,
          -1
        ]
      },
      "key": "fp:9f34d0bdb74e",
      "map_id": "66",
      "mmapper_cell": [
        23,
        -37,
        0
      ],
      "name": "Zaram Durinul"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:05:19.538Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
