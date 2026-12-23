---
id: "MAPEDIT.260"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "6a7729a0b3d182d5df806cdc59f0e457"
requested_at: "2026-10-31T23:09:14Z"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
stage: "in-progress"
branch: "mapedit/me1223-all"
worktree: "mume3d-me1223-opens"
assignment: {"session": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "name": "Mapedits", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-me1223-opens", "branch": "mapedit/me1223-all", "started": "2026-12-23T20:25:28Z"}
---

# MAPEDIT.260 — the ship looks amazing, but this square water piece and esp. the land around is strange.

## Request and captured context

```json
{
  "context": {
    "current_room": "110683",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110683"
  },
  "created_at": "2026-10-31T23:09:14Z",
  "description": "the ship looks amazing, but this square water piece and esp. the land around is strange.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6a7729a0b3d182d5df806cdc59f0e457",
  "rooms": [
    {
      "authored": {
        "centre": [
          52.0,
          -85.0
        ],
        "frame": "space:shallow-gulf",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          52.0,
          -85.0,
          -0.0969662889838219
        ]
      },
      "key": "mume:11113991",
      "map_id": "110683",
      "mmapper_cell": [
        52,
        -85,
        0
      ],
      "name": "Shallow Gulf"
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

## Batch 2026-11-01

Not geometry: routed to the water track (square water piece and the land round it). See docs/tasks/mapedit-batch-2026-11-01/README.md.

Triage 2026-11-07 (map-edit coordinator): another track's: water track.

## Root cause (2026-12-02)

Covered by FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1376 (The sea bed over a sunken room is cut as a square pit), and this ticket waits for it.
