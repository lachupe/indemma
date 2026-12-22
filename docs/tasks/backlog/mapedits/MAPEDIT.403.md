---
id: "MAPEDIT.403"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "8856f49ab4bf1b9fc00164bfd74423b4"
requested_at: "2026-11-07T01:09:27Z"
covered_by: "FIX.375"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T07:58:19Z"}
---

# MAPEDIT.403 — this whole line to the south is missing a side to the west. there is no exit west!

## Request and captured context

```json
{
  "context": {
    "current_room": "11482",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11482"
  },
  "created_at": "2026-11-07T01:09:27Z",
  "description": "this whole line to the south is missing a side to the west. there is no exit west!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8856f49ab4bf1b9fc00164bfd74423b4",
  "rooms": [
    {
      "authored": {
        "centre": [
          243,
          -173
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
          243,
          -173,
          0.84175443649292
        ]
      },
      "key": "mume:10565567",
      "map_id": "11482",
      "mmapper_cell": [
        243,
        -173,
        0
      ],
      "name": "Field of Stumps"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:25:11.156Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Triage 2026-11-07: a bug, not a hand fix: FIX.375.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.375 (open); stays open until that fix lands.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: a side drawn open where the room has no exit is FIX.375 (open until that fix lands).

## Worker 2026-12-01 (branch mapedit/land-200-200-1201)

Block B4 (open-land sides with no exit that look walkable; FIX.375 and this ticket are listed under B4 in docs/tasks/blocks/BLOCKS.md). 11482 west is closed, no exit, in edges.json. A side rule, not a hand edit: left for the Caves session.

## Audit 2026-12-20

Moved misfiled `owner: FIX.375` (status `open`) to `covered_by` and reset `owner: "unassigned"` so worker pickup is not falsely blocked.
