---
id: "MAPEDIT.348"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "mapedit-348"
request_id: "627882fcdb1414962cd134ef2110cf24"
requested_at: "2026-11-07T00:24:16Z"
covered_by: "FIX.377"
implementers: ["aebb31ff-d9bc-4720-9bc0-e7b2fcf7f0be", "mapedit-348"]
stage: "in-progress"
branch: "claude/mapedit-348-c1bef9"
worktree: "mapedit-348-c1bef9"
assignment: {"session": "aebb31ff-d9bc-4720-9bc0-e7b2fcf7f0be", "name": "mapedit-348", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mapedit-348-c1bef9", "branch": "claude/mapedit-348-c1bef9", "started": "2026-12-23T19:11:39Z"}
---

# MAPEDIT.348 — the ledge up, the zigzag is broken. It goes like back and forth for one level and there there is a d

## Request and captured context

```json
{
  "context": {
    "current_room": "110245",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110245"
  },
  "created_at": "2026-11-07T00:24:16Z",
  "description": "the ledge up, the zigzag is broken. It goes like back and forth for one level and there there is a drop down without ledge. Check how its added and how its rendered. there is like zig, but zag goes exactly same way back up",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "627882fcdb1414962cd134ef2110cf24",
  "rooms": [
    {
      "authored": {
        "centre": [
          216,
          -89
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
          216,
          -89,
          1.16380774974823
        ]
      },
      "key": "mume:1563588",
      "map_id": "110245",
      "mmapper_cell": [
        216,
        -89,
        0
      ],
      "name": "Bottom of a Goat Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:24:21.415Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Triage 2026-11-07: a bug, not a hand fix: FIX.377.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.377 (open); stays open until that fix lands.

Epic: FEAT.272 (exits down and up), 2026-11-17

## Map-edit worker 2026-12-01 (mapedit/land-200-100-1201)

Left open: block B10 (ways up and down, docs/tasks/blocks/BLOCKS.md) via FIX.377 (open, Epic FEAT.272), for the Caves session. Bottom of a Goat Trail 110245 has ways north, south, west and up; the zigzag ledge is the way up's drawing, a rule, not a hand line.

## Audit 2026-12-20

Moved misfiled `owner: FIX.377` (status `open`) to `covered_by` and reset `owner: "unassigned"` so worker pickup is not falsely blocked.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.377 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Already met by FIX.1305 (rock shelves, c1e8b6ec21, on main); nothing changed by this session. Data of 2026-12-23 12:31: way 110245:up|110346:down is drawn as a ledge with one course rising 6.32 to 9.88; the walked route goes north, then south up the shelf, then north again to 110346, with no fall over 0.29. Not checked in a picture. Rule test already on mapedit/me1223-b-rest (34a0e8dd9e). Views: m348:110245:side:east m348e:110245:eyes:90
