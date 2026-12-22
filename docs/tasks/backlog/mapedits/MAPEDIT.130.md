---
id: "MAPEDIT.130"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.130"
owner: "unassigned"
request_id: "2d2c6951ea1ac34d590bad29e2f5eaee"
requested_at: "2026-10-26T15:29:54Z"
closed: "2026-11-20"
---

# MAPEDIT.130 — and there is no exit north

## Request and captured context

```json
{
  "context": {
    "current_room": "114522",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "114522"
  },
  "created_at": "2026-10-26T15:29:54Z",
  "description": "and there is no exit north",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2d2c6951ea1ac34d590bad29e2f5eaee",
  "rooms": [
    {
      "authored": {
        "centre": [
          68.0,
          -78.0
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
          68.0,
          -78.0,
          0.907778561115265
        ]
      },
      "key": "mume:1967768",
      "map_id": "114522",
      "mmapper_cell": [
        68,
        -78,
        0
      ],
      "name": "Bend in the Road to the Grey Havens"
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
- **Reading**: Bend in the Road 114522: "A slow moving river prevents travel by foot eastwards with its slope appearing steep and muddy"; north of it the river 1199 ("Steep slopes rise upwards both to the north and south"). The same edge as MAPEDIT.129's south side.
- **Edit**: the sides_hand line of MAPEDIT.129 (114522 north = 1199 south, `cliff`); `readings.json` hand entry for mume:1967768 (north rock, cliff).
- **Result / bake**: as MAPEDIT.129: shows after the next release bake.
- **Undo**: as MAPEDIT.129, and drop mume:1967768's readings.json entry.
- **Visual**: pending the bake.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): reject. seems very approachable on the screenshot

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): besides MAPEDIT.129's cliff line on 114522 north, a height statement makes the drop real: heights_hand HS.684, Bend in the Road 114522 at least 3.0 over the river 1199 north of it ("slope appearing steep and muddy", "Steep slopes rise upwards both to the north and south"). Undo: drop HS.684. Visual acceptance: pending (shows after a bake).
