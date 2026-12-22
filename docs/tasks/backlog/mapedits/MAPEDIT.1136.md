---
id: "MAPEDIT.1136"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "a73d61a749e131d325e87105ffae8f36"
requested_at: "2026-11-20T01:12:13Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T07:59:37Z"}
---

# MAPEDIT.1136 — move this room to its parent s

## Request and captured context

```json
{
  "context": {
    "current_room": "111727",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111727"
  },
  "created_at": "2026-11-20T01:12:13Z",
  "description": "move this room to its parent s",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a73d61a749e131d325e87105ffae8f36",
  "rooms": [
    {
      "authored": {
        "centre": [
          586,
          -60
        ],
        "frame": "space:roughly-hewn-tunnel",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:roughly-hewn-tunnel",
        "position": [
          586,
          -60,
          0
        ]
      },
      "key": "mume:2665528",
      "map_id": "111727",
      "mmapper_cell": [
        586,
        -60,
        0
      ],
      "name": "Dark Burrow"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T01:12:18.909Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): not specced: 'its parents' is ambiguous; moving 111727 beside the Sleeping Barrack breaks its way down to 111728 directly below. Not staged.

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: move Dark Burrow 111727 next to its parent 111726 (the Sleeping Barrack) and move the room below, 111728, with it so the way down stays straight (one stack, one hand move).
