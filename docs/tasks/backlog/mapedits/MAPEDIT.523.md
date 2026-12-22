---
id: "MAPEDIT.523"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "a7246fe999faf05138a30606199e5cf1"
requested_at: "2026-11-07T17:53:37Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T07:58:25Z"}
---

# MAPEDIT.523 — i hope this is temporary. All sides for most rooms are gone., this room for example lacks proper sid

## Request and captured context

```json
{
  "context": {
    "current_room": "120445",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120445"
  },
  "created_at": "2026-11-07T17:53:37Z",
  "description": "i hope this is temporary. All sides for most rooms are gone., this room for example lacks proper side for the east and south",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a7246fe999faf05138a30606199e5cf1",
  "rooms": [
    {
      "authored": {
        "centre": [
          212.0,
          -101.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          212.0,
          -101.0,
          2.67493200302124
        ]
      },
      "key": "mume:9863828",
      "map_id": "120445",
      "mmapper_cell": [
        212,
        -101,
        0
      ],
      "name": "Dead End"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o523, o523e): hill rooms; east and south read as open hillside. Relief and side kind question; not fixed here. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user
