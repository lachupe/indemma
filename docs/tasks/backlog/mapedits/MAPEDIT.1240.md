---
id: "MAPEDIT.1240"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9e16d0ac43a15bbd70f5ccef72820e0b"
requested_at: "2026-11-26T21:37:22Z"
superseded_by: "FIX.795"
closed: "2026-12-12"
---

# MAPEDIT.1240 — i end up standing in the boulder here, on the edge, but still

## Request and captured context

```json
{
  "context": {
    "current_room": "113001",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113001"
  },
  "created_at": "2026-11-26T21:37:22Z",
  "description": "i end up standing in the boulder here, on the edge, but still",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "9e16d0ac43a15bbd70f5ccef72820e0b",
  "rooms": [
    {
      "authored": {
        "centre": [
          83.25,
          -70
        ],
        "frame": "",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          83,
          -70,
          0.332880437374115
        ]
      },
      "key": "mume:8612779",
      "map_id": "113001",
      "mmapper_cell": [
        83,
        -70,
        0
      ],
      "name": "Rocky Deadend"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-26T21:37:28.952Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.795 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Superseded 2026-12-11 by FIX.795

The way up or down in room 113001 (standing in the boulder on arrival) is a case FIX.795 lists (landed 2026-12-10, one record per way decided once in the bake). Recheck this room in FIX.795's shots; reopen with that evidence if it still fails. Closed 2026-12-11 in the MAPEDIT close pass: duplicate of FIX.795.
