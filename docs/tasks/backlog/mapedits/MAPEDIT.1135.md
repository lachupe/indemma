---
id: "MAPEDIT.1135"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bb1a5933fc17cecb2f08de40f91a1d4e"
requested_at: "2026-11-20T01:03:50Z"
closed: "2026-12-12"
---

# MAPEDIT.1135 — some flickering in this room

## Request and captured context

```json
{
  "context": {
    "current_room": "107788",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "107788"
  },
  "created_at": "2026-11-20T01:03:50Z",
  "description": "some flickering in this room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bb1a5933fc17cecb2f08de40f91a1d4e",
  "rooms": [
    {
      "authored": {
        "centre": [
          545,
          -75.25
        ],
        "frame": "",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          545,
          -75,
          2.80230975151062
        ]
      },
      "key": "mume:11804918",
      "map_id": "107788",
      "mmapper_cell": [
        545,
        -70,
        0
      ],
      "name": "Windswept Hills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T01:03:55.400Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Class

Linked 2026-11-21 (coordinator): flickering: the class is FIX.571; fixed with it.

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open: flicker, block B8 (docs/tasks/blocks/BLOCKS.md, listed there); no hand line in 107788 Windswept Hills draws a second surface.

## Root cause (2026-12-02)

Covered by FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Retake 2026-12-11

The verifier could not answer from the pictures (tools/verify_tickets.py apply): one still cannot show flicker; no shimmering z-fighting seen on the rock faces, only tree dither at upper right
Missing view: room 107788, two or more frames at the same pose a moment apart, plus a closer view of the rock faces

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (one still cannot show flicker; no shimmering z-fighting seen on the rock faces, only tree dither at upper right)
