---
id: "MAPEDIT.1235"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c5fba9a0064c6ef9fa99cfe6ad8f4e0b"
requested_at: "2026-11-25T23:57:21Z"
---

# MAPEDIT.1235 — big, blakc altar is missing or should be more prominent

## Request and captured context

```json
{
  "context": {
    "current_room": "118460",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118460"
  },
  "created_at": "2026-11-25T23:57:21Z",
  "description": "big, blakc altar is missing or should be more prominent",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "c5fba9a0064c6ef9fa99cfe6ad8f4e0b",
  "rooms": [
    {
      "authored": {
        "centre": [
          351,
          -111
        ],
        "frame": "space:small-cave-5",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:small-cave-5",
        "position": [
          351,
          -111,
          0
        ]
      },
      "key": "mume:3340316",
      "map_id": "118460",
      "mmapper_cell": [
        351,
        -111,
        0
      ],
      "name": "Black Altar"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:57:27.121Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.
