---
id: "MAPEDIT.133"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.133"
owner: "unassigned"
request_id: "1eb333655267daa1b6955946a03a7ec4"
requested_at: "2026-10-26T15:34:11Z"
closed: "2026-11-02"
---

# MAPEDIT.133 — this deadbranches door needs to be at least better then knee high

## Request and captured context

```json
{
  "context": {
    "current_room": "1126",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1126"
  },
  "created_at": "2026-10-26T15:34:11Z",
  "description": "this deadbranches door needs to be at least better then knee high",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1eb333655267daa1b6955946a03a7ec4",
  "rooms": [
    {
      "authored": {
        "centre": [
          58.0,
          -79.0
        ],
        "frame": "space:tunnel-s-end",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-watery-cave",
        "position": [
          58.0,
          -79.0,
          0.0
        ]
      },
      "key": "mume:16736073",
      "map_id": "1126",
      "mmapper_cell": [
        58,
        -79,
        0
      ],
      "name": "Bend in Slimy Tunnel"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance (2026-10-26):
Batch: MAPEDIT.128-137 (the Grey Havens road batch), branch `claude/mapedit-128-136-havens-road`, one quick gate (see MAPEDIT.128). Captures off screen on arch: `~/mume/storage/mapedit128/` (before = main c515a7520; after*); review page: the batch's picture page.
- **Reading**: Bend in Slimy Tunnel 1126, west door `deadbranches` (HIDDEN) to A Rat's Nest 1127: in a wall arch its leaf was the hedge's scrub kept to its proportions, 0.81 tall.
- **Edit**: code: `RoomDoors.hang_arch_leaf()`: a growth door whose name says branches (GrowthDoorway.look_of() `branches`) in an arch hangs GrowthDoorway's cut branches (`hang_branch_leaves()`, new `gap` parameter) to 0.85 of the arch's clear height.
- **Result**: the leaves stand 3.1-3.4 tall (probe); from 1126 looking west the arch is filled with heaped dead branches (`after8/1126-eyes270.png`). Every branch-named door in an arch changes the same way.
- **Undo**: revert the room_doors.gd / growth_doorway.gd hunk.
- **Visual**: not accepted yet.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
