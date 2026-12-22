---
id: "MAPEDIT.804"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "78253b80cec3ce89ad4fafdf23fbbb84"
requested_at: "2026-11-15T00:33:21Z"
closed: "2026-11-18"
---

# MAPEDIT.804 — fucking rock slab door 1n, make sure it goes away

## Request and captured context

```json
{
  "context": {
    "current_room": "2263",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2263"
  },
  "created_at": "2026-11-15T00:33:21Z",
  "description": "fucking rock slab door 1n, make sure it goes away",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "78253b80cec3ce89ad4fafdf23fbbb84",
  "rooms": [
    {
      "authored": {
        "centre": [
          144,
          -89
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
          144,
          -89,
          0.842391312122345
        ]
      },
      "key": "mume:15524351",
      "map_id": "2263",
      "mmapper_cell": [
        144,
        -89,
        0
      ],
      "name": "A Well-tended Plain"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:33:32.978Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Closed 2026-11-17: merged into FIX.483

The user, 2026-11-17: "combine existing tickets, no need to create new ones. May be merge the descriptions." and, on the proposal to close the outdated ones, "Yes, do both".
The request words are copied verbatim into FIX.483 (section "Merged in 2026-11-17: MAPEDIT.804 ..."); this record is kept as evidence, status superseded by FIX.483.
