---
id: "MAPEDIT.995"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "0c576242cd0c31c2d31600e2ea93a179"
requested_at: "2026-11-18T22:12:15Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T07:59:14Z"}
---

# MAPEDIT.995 — this "plane" may go back into the world. Needs proper baking, hills on the southern side, etc. With 

## Request and captured context

```json
{
  "context": {
    "current_room": "115146",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "115146"
  },
  "created_at": "2026-11-18T22:12:15Z",
  "description": "this \"plane\" may go back into the world. Needs proper baking, hills on the southern side, etc. With that place i mean all rooms south, south west, east up to exits down.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0c576242cd0c31c2d31600e2ea93a179",
  "rooms": [
    {
      "authored": {
        "centre": [
          508,
          -158
        ],
        "frame": "space:barren-hillocks",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:barren-hillocks",
        "position": [
          508,
          -158,
          0
        ]
      },
      "key": "mume:160301",
      "map_id": "115146",
      "mmapper_cell": [
        508,
        -158,
        0
      ],
      "name": "Barren Hillocks"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T22:12:21.043Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## fix/ground-bumps 2026-11-22 (A9 ground bumps worker)

Looked (main 6ff034652; picture t995-115146.png): Barren Hillocks 115146 and its neighbours are drawn as a flat rectangular plate of their own in empty land (a space's plate), not on the world's land: a layout question (put the rooms back in the world frame, then the bake's hills), not the height stage. Not fixed here.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user
