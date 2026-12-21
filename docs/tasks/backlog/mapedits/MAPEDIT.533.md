---
id: "MAPEDIT.533"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits batch processing"
request_id: "da8c725863afc4f35ed5036c3e7586c4"
requested_at: "2026-11-09T22:42:22Z"
stage: "in-progress"
branch: "mapedit/1221-pkg-1221"
worktree: "mume3d-me1221pkg"
stage_note: "Map-edit package 2026-12-21: edit written and reviewed, applied after 0.3.0, rides in the next shared bake"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits batch processing", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221", "started": "2026-12-21T21:59:25Z"}
---

# MAPEDIT.533 — watchhouse should leave openings to actually watch the surroundings

## Request and captured context

```json
{
  "context": {
    "current_room": "12690",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12690"
  },
  "created_at": "2026-11-09T22:42:22Z",
  "description": "watchhouse should leave openings to actually watch the surroundings",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "da8c725863afc4f35ed5036c3e7586c4",
  "rooms": [
    {
      "authored": {
        "centre": [
          285.0,
          -184.0
        ],
        "frame": "space:inside-the-watchtower-2",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:inside-the-watchtower-2",
        "position": [
          285.0,
          -184.0,
          0.0
        ]
      },
      "key": "mume:12850008",
      "map_id": "12690",
      "mmapper_cell": [
        285,
        -184,
        0
      ],
      "name": "Inside the Watchtower"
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

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 12690 "Inside the Watchtower" (Eregion, INDOORS, loadflag TOWER, data/map/rooms/012.txt) says "This perch affords an excellent view of the surrounding country-side"; its only exit is down to 12702 (Watchtower in the Plains).
- Today the game draws a tower as a building front outside and the room as an instance inside (docs/current/room-kinds.md, "Tower (building, entered)"). Only timber watch platforms with an open sky are drawn open (watch_platform(), WATCH_WORDS); stone towers get closed walls with no windows.
- No rule in room-kinds.md puts openings, arrow slits or windows in a lookout room's walls (docs/current/room-kinds.md, B.1; FEAT.322 is parked).
- Reply: the words promise a view, the drawn walls do not give one yet. Decision for the user, see the ask.

## Map-edit package 2026-12-21

One part belongs to FEAT.322; see its note of 2026-12-21.
