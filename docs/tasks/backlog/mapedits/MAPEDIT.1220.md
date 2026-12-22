---
id: "MAPEDIT.1220"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5492f73aa0d3c959464abd6cbd72f063"
requested_at: "2026-11-25T23:31:54Z"
closed: "2026-12-12"
---

# MAPEDIT.1220 — place where it belongs, below up exit

## Request and captured context

```json
{
  "context": {
    "current_room": "109827",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109827"
  },
  "created_at": "2026-11-25T23:31:54Z",
  "description": "place where it belongs, below up exit",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "5492f73aa0d3c959464abd6cbd72f063",
  "rooms": [
    {
      "authored": {
        "centre": [
          357,
          -12
        ],
        "frame": "space:the-trollshaws",
        "size": [
          1,
          1
        ],
        "storey": -5
      },
      "display": {
        "frame": "space:the-trollshaws",
        "position": [
          357,
          -12,
          -5
        ]
      },
      "key": "mume:2546042",
      "map_id": "109827",
      "mmapper_cell": [
        366,
        -6,
        0
      ],
      "name": "Bottom of a Tunnel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:31:59.696Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): no change: 109827 already stands straight under its up exit (1624628 at the same cell, one storey up). Not staged.

Track: FEAT.272 (ways up and down, 2026-11-29)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
