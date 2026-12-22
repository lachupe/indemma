---
id: "MAPEDIT.161"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.161"
owner: "unassigned"
request_id: "9d74eae069294c8d99b2c5389115076f"
requested_at: "2026-10-28T21:50:03Z"
closed: "2026-11-02"
---

# MAPEDIT.161 — even if this is not a legendhome, it should be part of the previous instance

## Request and captured context

```json
{
  "context": {
    "current_room": "102654",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "102654"
  },
  "created_at": "2026-10-28T21:50:03Z",
  "description": "even if this is not a legendhome, it should be part of the previous instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9d74eae069294c8d99b2c5389115076f",
  "rooms": [
    {
      "authored": {
        "centre": [
          23.0,
          -44.0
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
          23.0,
          -44.0,
          4.0523099899292
        ]
      },
      "key": "fp:e3d10d953eaa",
      "map_id": "102654",
      "mmapper_cell": [
        23,
        -44,
        0
      ],
      "name": "Curving Passageway"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

## Triage (2026-10-28)

Rooms: Curving Passageway, map id 102654, key fp:e3d10d953eaa, cell (23,-44,0); special_places group with 102653 (2 rooms, area the Blue Mountains, CITY terrain).
Legend home check: NOT in LEGEND_HOMES and not in data/special_places.json legend_homes. The user's words already allow for that: "even if this is not a legendhome", it belongs to the previous instance, so this is a membership edit, whichever answer MAPEDIT.160 reaches. Not in any hand space today. Open question for the processor: "previous instance" is read as the instance whose rooms precede it on the way in (the room before it on the path); name it from the map's exits before editing, and record the choice. Entrance involved: FEAT.141. Group with MAPEDIT.160 and 163.

Batch: MAPEDIT.160, 161, 163, 164 and 162 are one place (the Blue Mountains gate, cells x 23..32, y -48..-44), one worktree/spec if processed; MAPEDIT.159 is a look and goes with FEAT.144/145.

Outcome (2026-10-29): "previous instance" read as the Dwarven Halls of the Blue Mountains instance (its room 102653, Curving Passageway, lies one cell south on the way in; both stand on the path from the halls' Marble Staircase). 102654 (fp:e3d10d953eaa) is now a member of space:the-dwarven-halls-of-the-blue-mountains, in its the mapper cell (23,-44) of the instance frame; spec tools/place_by_hand/mapedit161_halls_passage.json. Consequence: its west way to Durin's Hall 102655 (a loose world room, part of MAPEDIT.160's block) now leaves the instance, a Portal/waymark like the other ways out. Not made a legend home (MAPEDIT.160 stays open). Undo: drop fp:e3d10d953eaa from the space's rooms. Look at: the passage inside the halls and the way out west. Visual acceptance: pending. Batch: branch mapedit/batch-159-173 (map-edit batch of 2026-10-29: MAPEDIT.159, 161, 171, 172, 173; 164 skipped).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
