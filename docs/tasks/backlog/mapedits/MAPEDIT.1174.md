---
id: "MAPEDIT.1174"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "32ed9ac5e87d000d84077cb2c57d6e65"
requested_at: "2026-11-25T22:22:27Z"
stage: "fixing"
branch: "mapedit/simple-1127@a2a945f06"
stage_note: "acceptance 2026-12-01: broken, see the record"
---

# MAPEDIT.1174 — west is actually a door, normal door, not rockslab

## Request and captured context

```json
{
  "context": {
    "current_room": "5598",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5598"
  },
  "created_at": "2026-11-25T22:22:27Z",
  "description": "west is actually a door, normal door, not rockslab",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "32ed9ac5e87d000d84077cb2c57d6e65",
  "rooms": [
    {
      "authored": {
        "centre": [
          321,
          -72
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          321,
          -72,
          -1
        ]
      },
      "key": "mume:14550950",
      "map_id": "5598",
      "mmapper_cell": [
        321,
        -71,
        0
      ],
      "name": "Tunnel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:22:32.836Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): 5598 west door_leaves kit, the kit's plain door instead of a flush slab (simple_1127_edits.json). Bake-read: the live capture is unchanged and too dark to read, so check after the next bake. Undo: drop the line. Visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> still a rockslab

## Root cause (2026-12-02)

Covered by FIX.794 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
