---
id: "MAPEDIT.215"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "mapedit-215"
request_id: "acf54fb71dda4a529f4ab0d1299ff2eb"
requested_at: "2026-10-31T13:40:46Z"
implementers: ["64285565-0a26-4adc-8e18-fb16884710d4", "mapedit-215"]
stage: "in-progress"
branch: "claude/mapedit-215-34339c"
worktree: "mapedit-215-34339c"
assignment: {"session": "64285565-0a26-4adc-8e18-fb16884710d4", "name": "mapedit-215", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mapedit-215-34339c", "branch": "claude/mapedit-215-34339c", "started": "2026-12-23T19:49:26Z"}
---

# MAPEDIT.215 — A Bend in the Tributary #900 (exits south, west; heavy iron bridge over a small delta to the west). 

## Request and captured context

```json
{
  "context": {
    "current_room": "900",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "current",
    "source": "chat (Claude session, typed by user, not in-game mrequest)",
    "viewed_room": "900"
  },
  "created_at": "2026-10-31T13:40:46Z",
  "description": "A Bend in the Tributary #900 (exits south, west; heavy iron bridge over a small delta to the west). 1. A depression at the left (west/south-west) corner of the river makes no sense: the ground dips into a pit with steep faceted walls beside the water. 2. A square blue corner of the river (hard right-angle water edge) adds to it. Water and bank follow the room grid instead of a natural bend. Description: the tributary bends west and south; banks too steep to leave the stream. So: a steep but smooth bank curving with the bend, no pits, no square corners. Part of the systemic water-handling problems; see the research note in chat.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "acf54fb71dda4a529f4ab0d1299ff2eb",
  "rooms": [
    {
      "authored": {
        "centre": [
          65.0,
          -60.0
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
          65.0,
          -60.0,
          0.0
        ]
      },
      "key": "900",
      "map_id": "900",
      "mmapper_cell": [
        65,
        -60,
        0
      ],
      "name": "A Bend in the Tributary"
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

## Batch 2026-10-31

Routed to the water track (BAKE.5, FIX.246): the pit and the square water corner are one class of bank bug, fixed at its source.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.246 (open); stays open until that fix lands.

Audit 2026-12-17: still open because its routed fix FIX.246 is itself superseded (2026-12-11, by FEAT.272); the pit and square water corner at #900 have no picture on record since.

## Audit 2026-12-20

Moved misfiled `owner: FIX.246` (status `superseded`) out of `owner` and reset `owner: "unassigned"` so worker pickup is not falsely blocked.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.295 covers it; this place is in its note of 2026-12-21.
