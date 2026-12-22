---
id: "MAPEDIT.154"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.154"
owner: "unassigned"
request_id: "b3411747f17f16061f6b359582732143"
requested_at: "2026-10-26T19:28:26Z"
closed: "2026-11-02"
---

# MAPEDIT.154 — squeeze this room 1n

## Request and captured context

```json
{
  "context": {
    "current_room": "7505",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7505"
  },
  "created_at": "2026-10-26T19:28:26Z",
  "description": "squeeze this room 1n",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b3411747f17f16061f6b359582732143",
  "rooms": [
    {
      "authored": {
        "centre": [
          389.0,
          -75.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 1
      },
      "display": {
        "frame": "",
        "position": [
          389.0,
          -75.0,
          3.22652173042297
        ]
      },
      "key": "mume:8484482",
      "map_id": "7505",
      "mmapper_cell": [
        389,
        -75,
        1
      ],
      "name": "Steep-walled Shelf"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-10-26): 7505 Steep-walled Shelf squeezed into the south half of 7032 Edge of the Moors' cell (389,-74.25, 1x0.5, storey 0); 7032 to the north half. Its hidden way west to 7045 now meets (was a jump of 3). Its way down to the river 7065 is now beside, not stacked (one-way-down stair/drop). HS.48: 7032 above 7505 by 3 (bake). Undo: drop the two lines and HS.48.

Batch: MAPEDIT.150-158 + FIX.302, branch claude/mapedit-150-158-bruinen (bde18f40d), spec tools/place_by_hand/mapedit150_158.json; arrows 291 -> 287 (gone: 6981<->6762, 7045<->7505; none new); gate: quick_gate on arch at 38729631b: 14/15 Godot + 31 python passed; red found_fresh_smoke only (the found refresh, the writer's); pictures: https://claude.ai/artifact/Vwm47vTwW14Atz3riGvoVw. Found refresh: needed (layout_hand rooms 13, spaces 2; the designated writer). 

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
