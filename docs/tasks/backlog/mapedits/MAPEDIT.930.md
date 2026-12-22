---
id: "MAPEDIT.930"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b856c198734430a51fcd176b5122a715"
requested_at: "2026-11-17T14:38:21Z"
superseded_by: "FIX.795"
closed: "2026-12-12"
---

# MAPEDIT.930 — add to the exit down problems. Huge stairway down, covered by a tiny grass piece, which is also flyi

## Request and captured context

```json
{
  "context": {
    "current_room": "120941",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120941"
  },
  "created_at": "2026-11-17T14:38:21Z",
  "description": "add to the exit down problems. Huge stairway down, covered by a tiny grass piece, which is also flying in the air about 0.5m above the ground. We need a proper exits down overhault",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b856c198734430a51fcd176b5122a715",
  "rooms": [
    {
      "authored": {
        "centre": [
          205,
          -124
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
          205,
          -124,
          1.51537024974823
        ]
      },
      "key": "mume:16754051",
      "map_id": "120941",
      "mmapper_cell": [
        205,
        -124,
        0
      ],
      "name": "Tall Grass below a Ledge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T14:38:39.089Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Epic: FEAT.272 (exits down and up), 2026-11-17

## Root cause (2026-12-02)

Covered by FIX.792, FIX.795 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Superseded 2026-12-11 by FIX.795

The way up or down in room 120941 (huge stair down under a flying grass piece) is a case FIX.795 lists (landed 2026-12-10, one record per way decided once in the bake). Recheck this room in FIX.795's shots; reopen with that evidence if it still fails. Closed 2026-12-11 in the MAPEDIT close pass: duplicate of FIX.795.
