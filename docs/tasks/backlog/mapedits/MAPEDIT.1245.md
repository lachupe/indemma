---
id: "MAPEDIT.1245"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "28d9140959b78216dfddaaccb4b61422"
requested_at: "2026-11-26T22:03:36Z"
landed: "eaf99d000b17 2026-12-10"
asked_user: "2026-12-16 eaf99d000b17 c9a1e7acd32034bf the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
superseded_by: "MAPEDIT.1465"
closed: "2026-12-18"
---

# MAPEDIT.1245 — this and room 1e flicker, but BELOW the pier. the pier is ok

## Request and captured context

```json
{
  "context": {
    "current_room": "1647",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1647"
  },
  "created_at": "2026-11-26T22:03:36Z",
  "description": "this and room 1e flicker, but BELOW the pier. the pier is ok",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "28d9140959b78216dfddaaccb4b61422",
  "rooms": [
    {
      "authored": {
        "centre": [
          35,
          -89
        ],
        "frame": "space:the-grey-havens",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          35,
          -89,
          0
        ]
      },
      "key": "mume:7638052",
      "map_id": "1647",
      "mmapper_cell": [
        35,
        -89,
        0
      ],
      "name": "Light Jetty"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-26T22:03:47.820Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Superseded 2026-12-17 by MAPEDIT.1465

A fresh request on the same room (MAPEDIT.1465, 2026-12-17) carries its ask; the page shows the new one only (FIX.791 step 6).
