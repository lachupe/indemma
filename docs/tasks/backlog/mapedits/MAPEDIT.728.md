---
id: "MAPEDIT.728"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits batch processing"
request_id: "e055d4646007873d381736d86211b8ea"
requested_at: "2026-11-14T16:03:15Z"
stage: "in-progress"
branch: "mapedit/1221-pkg-1221"
worktree: "mume3d-me1221pkg"
stage_note: "Map-edit package 2026-12-21: edit written and reviewed, applied after 0.3.0, rides in the next shared bake"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits batch processing", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221", "started": "2026-12-21T21:59:20Z"}
---

# MAPEDIT.728 — the openings somehow stopped working properly. There is an archway - a great one! But there is no wa

## Request and captured context

```json
{
  "context": {
    "current_room": "5048",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5048"
  },
  "created_at": "2026-11-14T16:03:15Z",
  "description": "the openings somehow stopped working properly. There is an archway - a great one! But there is no wall, the archway should have walls next to it.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e055d4646007873d381736d86211b8ea",
  "rooms": [
    {
      "authored": {
        "centre": [
          265,
          -81
        ],
        "frame": "space:the-old-castle-of-the-lone-lands",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-old-castle-of-the-lone-lands",
        "position": [
          265,
          -81,
          0
        ]
      },
      "key": "mume:481690",
      "map_id": "5048",
      "mmapper_cell": [
        265,
        -81,
        0
      ],
      "name": "Old Castle Gate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:03:20.316Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker me-1201d, 2026-12-01: block B5 (an archway exit with no wall either side, like MAPEDIT.1242); the side closers census on main's bake now lays closing pieces on 5048's west and east (55 and 99, kit none), but whether they read as walls beside the gate needs the B5 picture; left for the Caves session.

## Map-edit package 2026-12-21

One part belongs to FIX.793; see its note of 2026-12-21.
