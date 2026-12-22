---
id: "MAPEDIT.157"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.157"
owner: "unassigned"
request_id: "36762012bd96f73571beea63512f1a5f"
requested_at: "2026-10-26T19:41:42Z"
closed: "2026-11-02"
---

# MAPEDIT.157 — The description states - a wall of jagged rocks. Why is there still a city wall? Please, file a bug 

## Request and captured context

```json
{
  "context": {
    "current_room": "15679",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15679"
  },
  "created_at": "2026-10-26T19:41:42Z",
  "description": "The description states - a wall of jagged rocks. Why is there still a city wall? Please, file a bug to review such placements.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "36762012bd96f73571beea63512f1a5f",
  "rooms": [
    {
      "authored": {
        "centre": [
          371.0,
          -91.0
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
          371.0,
          -91.0,
          1.55188524723053
        ]
      },
      "key": "mume:6895990",
      "map_id": "15679",
      "mmapper_cell": [
        371,
        -91,
        0
      ],
      "name": "Narrow Field"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-10-26): readings.json hand entries: 15679 south and 15667 north crag (rock) from both rooms' words. Cause: readings_sides read 15667's "A low, jagged wall" as a built (stone) side; also the river-bend gravel bar turned rock open (client: MapPresentation.words_over_bar(), FIX.302). Undo: drop the two entries.

Batch: MAPEDIT.150-158 + FIX.302, branch claude/mapedit-150-158-bruinen (bde18f40d), spec tools/place_by_hand/mapedit150_158.json; arrows 291 -> 287 (gone: 6981<->6762, 7045<->7505; none new); gate: quick_gate on arch at 38729631b: 14/15 Godot + 31 python passed; red found_fresh_smoke only (the found refresh, the writer's); pictures: https://claude.ai/artifact/Vwm47vTwW14Atz3riGvoVw. Found refresh: needed (layout_hand rooms 13, spaces 2; the designated writer). 

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
