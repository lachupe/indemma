---
id: "MAPEDIT.805"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "44cbdc4231f3d48cecb60bce5f8a97d2"
requested_at: "2026-11-15T00:35:29Z"
superseded_by: "FIX.796"
closed: "2026-12-12"
---

# MAPEDIT.805 — flickering as hell here

## Request and captured context

```json
{
  "context": {
    "current_room": "17246",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17246"
  },
  "created_at": "2026-11-15T00:35:29Z",
  "description": "flickering as hell here",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "44cbdc4231f3d48cecb60bce5f8a97d2",
  "rooms": [
    {
      "authored": {
        "centre": [
          186,
          -65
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
          186,
          -65,
          1.25849187374115
        ]
      },
      "key": "mume:1778839",
      "map_id": "17246",
      "mmapper_cell": [
        186,
        -65,
        0
      ],
      "name": "Fishing Supplies Store"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:35:34.923Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open: flicker, block B8 (listed there). No hand line draws a second surface: the room's only hand line is MAPEDIT.808's instance (landed 2026-11-16, after this request of 11-15), so the store is no longer drawn in the town where it flickered; the B8 session should confirm it inside the instance.

## Root cause (2026-12-02)

Covered by FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Superseded 2026-12-11 by FIX.796

The flicker in room 17246 (flicker) is a case FIX.796 lists (landed 2026-12-11, one surface, one light, one water). Recheck this room in FIX.796's shots; reopen with that evidence if it still flickers. Closed 2026-12-11 in the MAPEDIT close pass: duplicate of FIX.796.
