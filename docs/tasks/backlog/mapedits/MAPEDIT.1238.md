---
id: "MAPEDIT.1238"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "64fdbb1819fae5894eb6b8306232f26b"
requested_at: "2026-11-26T00:01:22Z"
stage: "shots"
stage_note: "triage 2026-12-01: a landing or hand spec names it; verify pictures before the user"
---

# MAPEDIT.1238 — there should be water and some morass

## Request and captured context

```json
{
  "context": {
    "current_room": "109740",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109740"
  },
  "created_at": "2026-11-26T00:01:22Z",
  "description": "there should be water and some morass",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "64fdbb1819fae5894eb6b8306232f26b",
  "rooms": [
    {
      "authored": {
        "centre": [
          360,
          -22
        ],
        "frame": "space:the-trollshaws",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-trollshaws",
        "position": [
          360,
          -22,
          0
        ]
      },
      "key": "mume:4650450",
      "map_id": "109740",
      "mmapper_cell": [
        372,
        -22,
        0
      ],
      "name": "Underground Morass"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-26T00:01:27.924Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
