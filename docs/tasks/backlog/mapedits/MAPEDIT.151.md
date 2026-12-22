---
id: "MAPEDIT.151"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.151"
owner: "unassigned"
request_id: "cfa4d6b75bced76bcf476d60af62fd7b"
requested_at: "2026-10-26T19:19:36Z"
closed: "2026-11-02"
---

# MAPEDIT.151 — i guess this room needs to be lower, on the same level as the river. This is not source of the water

## Request and captured context

```json
{
  "context": {
    "current_room": "6982",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6982"
  },
  "created_at": "2026-10-26T19:19:36Z",
  "description": "i guess this room needs to be lower, on the same level as the river. This is not source of the water here",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "cfa4d6b75bced76bcf476d60af62fd7b",
  "rooms": [
    {
      "authored": {
        "centre": [
          384.0,
          -71.0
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
          384.0,
          -71.0,
          2.31147837638855
        ]
      },
      "key": "mume:4234874",
      "map_id": "6982",
      "mmapper_cell": [
        384,
        -71,
        0
      ],
      "name": "North Bruinen"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-10-26): HS.45 (heights_hand.json, kind share): 6983, 6982, 6981 on one level (6982 stood 10.6 between 4.8 and 4.8, so the water poured out of it both ways). NEEDS A RELEASE BAKE; trial bake pictured. With 152/153 6982 also moves half a cell west. Undo: drop HS.45.

Batch: MAPEDIT.150-158 + FIX.302, branch claude/mapedit-150-158-bruinen (bde18f40d), spec tools/place_by_hand/mapedit150_158.json; arrows 291 -> 287 (gone: 6981<->6762, 7045<->7505; none new); gate: quick_gate on arch at 38729631b: 14/15 Godot + 31 python passed; red found_fresh_smoke only (the found refresh, the writer's); pictures: https://claude.ai/artifact/Vwm47vTwW14Atz3riGvoVw. Found refresh: needed (layout_hand rooms 13, spaces 2; the designated writer). 

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
