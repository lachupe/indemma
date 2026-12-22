---
id: "MAPEDIT.1009"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0d7592367bff2ed363e54a4d7f4aa856"
requested_at: "2026-11-18T23:24:53Z"
superseded_by: "MAPEDIT.1422"
closed: "2026-12-11"
---

# MAPEDIT.1009 — one mnore time - why are there white boulders to the south? The cave entrance is totally covered by 

## Request and captured context

```json
{
  "context": {
    "current_room": "200",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "200"
  },
  "created_at": "2026-11-18T23:24:53Z",
  "description": "one mnore time - why are there white boulders to the south? The cave entrance is totally covered by them, its hidden",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0d7592367bff2ed363e54a4d7f4aa856",
  "rooms": [
    {
      "authored": {
        "centre": [
          60,
          -44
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
          60,
          -44,
          0.126926586031914
        ]
      },
      "key": "mume:6471048",
      "map_id": "200",
      "mmapper_cell": [
        60,
        -44,
        0
      ],
      "name": "Worn Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:24:59.078Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Capture rooms: 200, 1009

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> The white slab still completelly covers the cave-entrance to the instance. Keep the slab, move the cave to the north, just into the contact zone with the room

## Root cause (2026-12-02)

Covered by FIX.791, FIX.794 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Superseded 2026-12-10 by MAPEDIT.1422

A fresh request on the same room (MAPEDIT.1422, 2026-12-10) carries its ask; the page shows the new one only (FIX.791 step 6).
