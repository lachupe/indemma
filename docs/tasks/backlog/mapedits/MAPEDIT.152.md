---
id: "MAPEDIT.152"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.152"
owner: "unassigned"
request_id: "b0ddd9f04c76d55572fc36661f4cb388"
requested_at: "2026-10-26T19:24:13Z"
closed: "2026-11-02"
---

# MAPEDIT.152 — Lets move this room and room 1s about half a room to the west. Into the free rooms Or even full room

## Request and captured context

```json
{
  "context": {
    "current_room": "6819",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6819"
  },
  "created_at": "2026-10-26T19:24:13Z",
  "description": "Lets move this room and room 1s about half a room to the west. Into the free rooms Or even full room to the west if it works out. Also take the two river rooms to the east (1e and 1s 1e) and also move them to the west. Expand the corner room if needed. See followup ticket",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b0ddd9f04c76d55572fc36661f4cb388",
  "rooms": [
    {
      "authored": {
        "centre": [
          383.0,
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
          383.0,
          -71.0,
          2.72333550453186
        ]
      },
      "key": "mume:2626966",
      "map_id": "6819",
      "mmapper_cell": [
        383,
        -71,
        0
      ],
      "name": "Cliff over the Bruinen"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-10-26): 6819 Cliff over the Bruinen and 6984 A Copse half a cell west into the free cells (copse narrowed to 0.5); river 6982 half west, 6981 half west and 1.5 wide (reaches 6762); corner 6983 widened west to 1.5. 6818 north still meets over half a side. Undo: drop the spec's lines for 6819, 6984, 6982, 6981, 6983. Bake needed for the water's course (trial pictured).

Batch: MAPEDIT.150-158 + FIX.302, branch claude/mapedit-150-158-bruinen (bde18f40d), spec tools/place_by_hand/mapedit150_158.json; arrows 291 -> 287 (gone: 6981<->6762, 7045<->7505; none new); gate: quick_gate on arch at 38729631b: 14/15 Godot + 31 python passed; red found_fresh_smoke only (the found refresh, the writer's); pictures: https://claude.ai/artifact/Vwm47vTwW14Atz3riGvoVw. Found refresh: needed (layout_hand rooms 13, spaces 2; the designated writer). 

## Hill trial (2026-10-27)

The user, after the landing: "That one hill completelly going away and being replaced by a rocks line - may be move this 2-3 rooms
that occupied it fully a bit to the east? Like squeeze them in and still have a hill? As an experiment." Then: "Keep the hill trial".
Spec lines changed: 6819 at 382.75 x 0.5 (east half of its cell), 6984 at 382.5 x 0.5 (a quarter cell failed verify: its plate
painted as river), 6981 at 383.375 x 1.25. The free column (382,-71) and most of (382,-72) is land again and the bake raises the
ridge there. Arrows 295 as main; no new exit that does not meet. Trial bake verify ok (found diff 0 entries; bake input refreshed in
the trial checkout only). Needs the release bake. Pictures: https://claude.ai/artifact/WLsHp3fxaxmXSnJVo41X8o
Undo: put back the spec's previous 6819, 6984, 6981 lines (git history of tools/place_by_hand/mapedit150_158.json) and apply.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
