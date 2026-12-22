---
id: "MAPEDIT.366"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "98087969ea9e064a0f2617a26b57adba"
requested_at: "2026-11-07T00:41:41Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T07:58:10Z"}
---

# MAPEDIT.366 — there are SO many room claiming to be hills, and so many exits blocks in all directions, yet the who

## Request and captured context

```json
{
  "context": {
    "current_room": "120791",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120791"
  },
  "created_at": "2026-11-07T00:41:41Z",
  "description": "there are SO many room claiming to be hills, and so many exits blocks in all directions, yet the whole area is like plain flat - Why?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "98087969ea9e064a0f2617a26b57adba",
  "rooms": [
    {
      "authored": {
        "centre": [
          214,
          -112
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
          214,
          -112,
          3.73980975151062
        ]
      },
      "key": "mume:11602112",
      "map_id": "120791",
      "mmapper_cell": [
        214,
        -112,
        0
      ],
      "name": "Sloping Hill"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:41:46.287Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Triage 2026-11-07: a bug, not a hand fix: FIX.376.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.376 (open); stays open until that fix lands.

## Worker 2026-12-01 (branch mapedit/land-200-200-1201)

Block B7 (ground: rooms named as hills on flat land; FIX.376 is listed under B7 in docs/tasks/blocks/BLOCKS.md). A rule of the relief/planes solve, not a hand edit: left for the Caves session.

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Audit 2026-12-20

Moved misfiled `owner: FIX.376` (status `superseded`) out of `owner` and reset `owner: "unassigned"` so worker pickup is not falsely blocked.
