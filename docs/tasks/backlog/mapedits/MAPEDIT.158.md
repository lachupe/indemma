---
id: "MAPEDIT.158"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.158"
owner: "unassigned"
request_id: "09ae1a0efa660152508611310538431c"
requested_at: "2026-10-26T21:51:50Z"
closed: "2026-11-02"
---

# MAPEDIT.158 — this whole level of Under and Overhang fits perfectly in the actual world. No need to make it an ins

## Request and captured context

```json
{
  "context": {
    "current_room": "7408",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7408"
  },
  "created_at": "2026-10-26T21:51:50Z",
  "description": "this whole level of Under and Overhang fits perfectly in the actual world. No need to make it an instance.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "09ae1a0efa660152508611310538431c",
  "rooms": [
    {
      "authored": {
        "centre": [
          407.0,
          -65.0
        ],
        "frame": "space:under-an-overhang",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:under-an-overhang",
        "position": [
          407.0,
          -65.0,
          0.0
        ]
      },
      "key": "mume:11593995",
      "map_id": "7408",
      "mmapper_cell": [
        407,
        -65,
        0
      ],
      "name": "Under an Overhang"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-10-26): space:under-an-overhang (S-8 cave of 7407, 7447, 7448, 7408, 7410, 116024) rejected: the six rooms stand in the world in their own MMapper cells, all free; its 4 ways in are gone. Child space:the-corridor-2 keeps its stairwell from 7410 (found refresh re-parents it). Undo: drop the rejection.

Batch: MAPEDIT.150-158 + FIX.302, branch claude/mapedit-150-158-bruinen (bde18f40d), spec tools/place_by_hand/mapedit150_158.json; arrows 291 -> 287 (gone: 6981<->6762, 7045<->7505; none new); gate: quick_gate on arch at 38729631b: 14/15 Godot + 31 python passed; red found_fresh_smoke only (the found refresh, the writer's); pictures: https://claude.ai/artifact/Vwm47vTwW14Atz3riGvoVw. Found refresh: needed (layout_hand rooms 13, spaces 2; the designated writer). 

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
