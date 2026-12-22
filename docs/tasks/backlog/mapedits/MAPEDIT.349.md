---
id: "MAPEDIT.349"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "995abea4288de8592d0f85cc6852fb59"
requested_at: "2026-11-07T00:26:54Z"
covered_by: "FIX.375"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T07:58:04Z"}
---

# MAPEDIT.349 — exit north here lookquite approachable

## Request and captured context

```json
{
  "context": {
    "current_room": "120267",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120267"
  },
  "created_at": "2026-11-07T00:26:54Z",
  "description": "exit north here lookquite approachable",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "995abea4288de8592d0f85cc6852fb59",
  "rooms": [
    {
      "authored": {
        "centre": [
          219,
          -96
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
          219,
          -96,
          2.42612099647522
        ]
      },
      "key": "mume:15714566",
      "map_id": "120267",
      "mmapper_cell": [
        219,
        -96,
        0
      ],
      "name": "Rolling Hillocks"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:26:59.785Z"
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

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o349): north is a dark rock line with gaps; relief question. For the user's look. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Map-edit worker 2026-12-01 (mapedit/land-200-100-1201)

Left open: block B4 (open-land sides with no exit that look walkable) via FIX.375, for the Caves session. Rolling Hillocks 120267 has ways south and west only (map 2026-11-25): north has no exit and should read closed.

## Audit 2026-12-20

Moved misfiled `owner: FIX.375` (status `open`) to `covered_by` and reset `owner: "unassigned"` so worker pickup is not falsely blocked.
