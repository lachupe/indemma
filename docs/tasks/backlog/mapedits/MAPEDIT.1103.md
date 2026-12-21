---
id: "MAPEDIT.1103"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits batch processing"
request_id: "bda54f6c93e48a1b0eb5476c316bf9ca"
requested_at: "2026-11-19T23:53:56Z"
stage: "in-progress"
branch: "mapedit/1221-tree-village"
worktree: "mume3d-me1221i"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits batch processing", "machine": "archalpha", "worktree": "mume3d-me1221i", "branch": "mapedit/1221-tree-village", "started": "2026-12-21T20:30:34Z"}
---

# MAPEDIT.1103 — make it the same instance as D, move it above the room

## Request and captured context

```json
{
  "context": {
    "current_room": "116556",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116556"
  },
  "created_at": "2026-11-19T23:53:56Z",
  "description": "make it the same instance as D, move it above the room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bda54f6c93e48a1b0eb5476c316bf9ca",
  "rooms": [
    {
      "authored": {
        "centre": [
          244,
          -187
        ],
        "frame": "space:the-river-bottom",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-river-bottom",
        "position": [
          244,
          -187,
          0
        ]
      },
      "key": "fp:ef1d3f84db63",
      "map_id": "116556",
      "mmapper_cell": [
        244,
        -187,
        0
      ],
      "name": "A Flooded Shaft"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T23:54:05.183Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): not specced: 'same instance as D' is unclear (which room D is, which instance); needs the user. Not staged.
