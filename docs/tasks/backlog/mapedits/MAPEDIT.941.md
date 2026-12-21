---
id: "MAPEDIT.941"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits batch processing"
request_id: "7f36a6f490f92594eb09b1fed1530bf2"
requested_at: "2026-11-17T20:20:08Z"
stage: "in-progress"
branch: "mapedit/1221-pkg-1221"
worktree: "mume3d-me1221pkg"
stage_note: "Map-edit package 2026-12-21: edit written and reviewed, applied after 0.3.0, rides in the next shared bake"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits batch processing", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221", "started": "2026-12-21T21:59:20Z"}
---

# MAPEDIT.941 — make this rooms floor more even and if possible, as description suggests "enclosed ingranite"

## Request and captured context

```json
{
  "context": {
    "current_room": "8343",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8343"
  },
  "created_at": "2026-11-17T20:20:08Z",
  "description": "make this rooms floor more even and if possible, as description suggests \"enclosed ingranite\"",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7f36a6f490f92594eb09b1fed1530bf2",
  "rooms": [
    {
      "authored": {
        "centre": [
          462,
          -57.25
        ],
        "frame": "",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          462,
          -57,
          13.277853012085
        ]
      },
      "key": "mume:2297987",
      "map_id": "8343",
      "mmapper_cell": [
        462,
        -60,
        0
      ],
      "name": "Animal Pen"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T20:20:14.090Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open: an even floor is the land solve, block B7; "enclosed in granite": the pen's east, south and west are already cliff sides (readings.json, MAPEDIT.91), but the land falls away round it (side facts: down 6 south, 19 east); setting it into the land (heights_hand `set_in`) would raise its neighbours by that much, so it waits on B7.

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1372 (What a reading says about a side does not reach the side's pieces).
