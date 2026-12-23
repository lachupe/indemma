---
id: "MAPEDIT.1231"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "10760d8e7c6234ca930a94dce71ed608"
requested_at: "2026-11-25T23:54:12Z"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
stage: "in-progress"
branch: "mapedit/me1223-all"
worktree: "mume3d-me1223-opens"
assignment: {"session": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "name": "Mapedits", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-me1223-opens", "branch": "mapedit/me1223-all", "started": "2026-12-23T20:25:17Z"}
---

# MAPEDIT.1231 — the entrance east does not touch the wall

## Request and captured context

```json
{
  "context": {
    "current_room": "16026",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "16026"
  },
  "created_at": "2026-11-25T23:54:12Z",
  "description": "the entrance east does not touch the wall",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "10760d8e7c6234ca930a94dce71ed608",
  "rooms": [
    {
      "authored": {
        "centre": [
          381,
          -110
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
          381,
          -110,
          1.94973909854889
        ]
      },
      "key": "mume:5474251",
      "map_id": "16026",
      "mmapper_cell": [
        381,
        -110,
        0
      ],
      "name": "Confluence of Two Streams"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:54:18.104Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1382 (A cave mouth in a stream bank is refused, and a loose rock stands there instead), and this ticket waits for it.
