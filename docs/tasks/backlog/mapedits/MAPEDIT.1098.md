---
id: "MAPEDIT.1098"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "addb8bce7a4b98aa44a6ffbf5ed7b2ee"
requested_at: "2026-11-19T23:39:03Z"
---

# MAPEDIT.1098 — elven bed is like 0.5m long

## Request and captured context

```json
{
  "context": {
    "current_room": "110721",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110721"
  },
  "created_at": "2026-11-19T23:39:03Z",
  "description": "elven bed is like 0.5m long",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "addb8bce7a4b98aa44a6ffbf5ed7b2ee",
  "rooms": [
    {
      "authored": {
        "centre": [
          56,
          -94
        ],
        "frame": "space:small-farmhouse",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          55,
          -87,
          0.692722499370575
        ]
      },
      "key": "mume:2231324",
      "map_id": "110721",
      "mmapper_cell": [
        56,
        -94,
        0
      ],
      "name": "Small Farmhouse"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T23:39:12.457Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Class

Linked 2026-11-21 (coordinator): furniture off size (elven bed 0.5 m): the class is FIX.589; fixed with it.
