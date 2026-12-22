---
id: "MAPEDIT.778"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d2abc31c4c1f78712729448a5bd5daad"
requested_at: "2026-11-14T23:45:32Z"
superseded_by: "MAPEDIT.860"
closed: "2026-12-21"
---

# MAPEDIT.778 — 1 west of here flickers like crazy

## Request and captured context

```json
{
  "context": {
    "current_room": "105219",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "105219"
  },
  "created_at": "2026-11-14T23:45:32Z",
  "description": "1 west of here flickers like crazy",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d2abc31c4c1f78712729448a5bd5daad",
  "rooms": [
    {
      "authored": {
        "centre": [
          395,
          -5
        ],
        "frame": "space:northern-entrance-of-the-last-homely-home",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          394,
          -19,
          0
        ]
      },
      "key": "mume:8138978",
      "map_id": "105219",
      "mmapper_cell": [
        395,
        -5,
        0
      ],
      "name": "White Platform with a Pavilion"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:45:37.294Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker me-1201d, 2026-12-01: Rivendell (105219 White Platform with a Pavilion), the Cities track's, and flicker is block B8 (its proof room: props flush with the floor); skipped here.

## Root cause (2026-12-02)

Covered by FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Superseded 2026-12-21 by MAPEDIT.860

The same flicker at 105219; MAPEDIT.860 holds the ask and the later words. Audit 2026-12-21, reviewed by Fable.

## Map-edit package 2026-12-21

The flicker belongs with MAPEDIT.860: a fresh picture comes first.
