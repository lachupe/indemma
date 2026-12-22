---
id: "MAPEDIT.955"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "8b962870f4bb1da4f2a32ea25eedc17e"
requested_at: "2026-11-17T21:26:33Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T07:59:08Z"}
---

# MAPEDIT.955 — this is cool, that the quarry os deep. may be shouldn't be that deep. But ok. at least one side thou

## Request and captured context

```json
{
  "context": {
    "current_room": "120760",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120760"
  },
  "created_at": "2026-11-17T21:26:33Z",
  "description": "this is cool, that the quarry os deep. may be shouldn't be that deep. But ok. at least one side though (west) should be a bit more approachable - there got to be some entrance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8b962870f4bb1da4f2a32ea25eedc17e",
  "rooms": [
    {
      "authored": {
        "centre": [
          208,
          -109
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
          208,
          -109,
          -0.75492525100708
        ]
      },
      "key": "mume:5648715",
      "map_id": "120760",
      "mmapper_cell": [
        208,
        -109,
        0
      ],
      "name": "Ancient Stone Quarry"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T21:26:38.588Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Worker 2026-12-01 (branch mapedit/land-200-200-1201)

Block B7 (ground: the walk across a joined side). The quarry 120760 floor -3.8, its one exit west to 120758 at 13.2 (an open, level exit): the doorway rule of B7 (bake/doorways.py) holds the walk at the grade between those floors; how deep the quarry lies is the relief's (its words: "carved into this eighty foot high hump of grey rock that protrudes from the plains"). Left for the Caves session.

## Canyon rule 2026-12-21

The user decided the default: a walked path across a canyon goes down some, not much, and is never its deepest room (ADR 0451, built by FIX.1400). The hand lines in the map-edit package of 2026-12-21 stay for this place.
