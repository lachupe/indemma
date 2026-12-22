---
id: "MAPEDIT.801"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "eba645383a24bd206f68f909e647fa81"
requested_at: "2026-11-15T00:05:30Z"
closed: "2026-11-15"
---

# MAPEDIT.801 — why is there an archway without walls to the east. Even non dwarven one

## Request and captured context

```json
{
  "context": {
    "current_room": "68",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "68"
  },
  "created_at": "2026-11-15T00:05:30Z",
  "description": "why is there an archway without walls to the east. Even non dwarven one",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "eba645383a24bd206f68f909e647fa81",
  "rooms": [
    {
      "authored": {
        "centre": [
          25,
          -39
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
          25,
          -39,
          -1
        ]
      },
      "key": "fp:558488fcc924",
      "map_id": "68",
      "mmapper_cell": [
        24,
        -36,
        0
      ],
      "name": "Gabil Felak"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:05:45.718Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
