---
id: "MAPEDIT.1129"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4c2c8d3203402ab1fa78fde60953c04c"
requested_at: "2026-11-20T00:52:51Z"
stage: "fixing"
stage_note: "acceptance 2026-12-01: broken, see the record"
---

# MAPEDIT.1129 — one thing. Icon for this place is 4 storey cottage. It's really almost never fitting where you place

## Request and captured context

```json
{
  "context": {
    "current_room": "9576",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9576"
  },
  "created_at": "2026-11-20T00:52:51Z",
  "description": "one thing. Icon for this place is 4 storey cottage. It's really almost never fitting where you place it. THis is a small house in a small village. And most importantly place it in the southern room, next to the north border",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4c2c8d3203402ab1fa78fde60953c04c",
  "rooms": [
    {
      "authored": {
        "centre": [
          504,
          -68
        ],
        "frame": "space:bee-keepers-abode",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bee-keepers-abode",
        "position": [
          504,
          -68,
          0
        ]
      },
      "key": "mume:6446024",
      "map_id": "9576",
      "mmapper_cell": [
        504,
        -68,
        0
      ],
      "name": "Bee-keeper's Abode"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:52:56.761Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Class

Linked 2026-11-21 (coordinator): icon wrong kind or size (special objects): the class is FEAT.287; fixed with it.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Not solved, fresh screenshot, fable list.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
