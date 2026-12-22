---
id: "MAPEDIT.790"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c3048bb248827a9a6c94f98433644bc1"
requested_at: "2026-11-14T23:56:41Z"
closed: "2026-11-20"
---

# MAPEDIT.790 — what happened here? Where is the east side block? It's fully open

## Request and captured context

```json
{
  "context": {
    "current_room": "101262",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "101262"
  },
  "created_at": "2026-11-14T23:56:41Z",
  "description": "what happened here? Where is the east side block? It's fully open",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c3048bb248827a9a6c94f98433644bc1",
  "rooms": [
    {
      "authored": {
        "centre": [
          459,
          -55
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
          459,
          -55,
          14.7554349899292
        ]
      },
      "key": "mume:15741525",
      "map_id": "101262",
      "mmapper_cell": [
        459,
        -56,
        0
      ],
      "name": "A Slag Pit"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:56:47.024Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): data/overlays/sides_hand.json line slag-pit-rock-path (rock): A Slag Pit 101262 east and Rocky Path 8291 north, the two open sides facing the same empty cell. Undo: drop the line. Visual acceptance: pending.
