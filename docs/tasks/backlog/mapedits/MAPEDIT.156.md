---
id: "MAPEDIT.156"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.156"
owner: "unassigned"
request_id: "830ee32603fde72a49a89760843ee3ac"
requested_at: "2026-10-26T19:39:47Z"
closed: "2026-11-02"
---

# MAPEDIT.156 — this room is supposedly Above, but seems to be the lowest one around

## Request and captured context

```json
{
  "context": {
    "current_room": "97263",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "97263"
  },
  "created_at": "2026-10-26T19:39:47Z",
  "description": "this room is supposedly Above, but seems to be the lowest one around",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "830ee32603fde72a49a89760843ee3ac",
  "rooms": [
    {
      "authored": {
        "centre": [
          374.0,
          -88.0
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
          374.0,
          -88.0,
          2.32591700553894
        ]
      },
      "key": "mume:9790312",
      "map_id": "97263",
      "mmapper_cell": [
        374,
        -88,
        0
      ],
      "name": "Above a Ledge"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-10-26): HS.46/HS.47: 97263 Above a Ledge above Ancient Road 15556 and Barren Field 15691 (its two CLIMB ways) by 3. It stood 10.7 under 15556 (10.8). NEEDS A RELEASE BAKE; trial pictured. Undo: drop HS.46, HS.47.

Batch: MAPEDIT.150-158 + FIX.302, branch claude/mapedit-150-158-bruinen (bde18f40d), spec tools/place_by_hand/mapedit150_158.json; arrows 291 -> 287 (gone: 6981<->6762, 7045<->7505; none new); gate: quick_gate on arch at 38729631b: 14/15 Godot + 31 python passed; red found_fresh_smoke only (the found refresh, the writer's); pictures: https://claude.ai/artifact/Vwm47vTwW14Atz3riGvoVw. Found refresh: needed (layout_hand rooms 13, spaces 2; the designated writer). 

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
