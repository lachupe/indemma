---
id: "MAPEDIT.129"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.129"
owner: "unassigned"
request_id: "cc6e50a288fabdeb2092b6d0e25162bf"
requested_at: "2026-10-26T15:29:34Z"
closed: "2026-11-02"
---

# MAPEDIT.129 — north and south in this room are not passable. make them look like it

## Request and captured context

```json
{
  "context": {
    "current_room": "1199",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1199"
  },
  "created_at": "2026-10-26T15:29:34Z",
  "description": "north and south in this room are not passable. make them look like it",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "cc6e50a288fabdeb2092b6d0e25162bf",
  "rooms": [
    {
      "authored": {
        "centre": [
          68.0,
          -77.0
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
          -77.0,
          0.0
        ]
      },
      "key": "mume:9380392",
      "map_id": "1199",
      "mmapper_cell": [
        68,
        -77,
        0
      ],
      "name": "A Fast Flowing River"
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
- **Reading**: A Fast Flowing River 1199: "Steep slopes rise upwards both to the north and south. It would be difficult to get a grip anywhere on the riverbank". Its south side was the side table's `bank` (a soft rise); its north has the one-way way down from Among Long Grass 1197.
- **Edit**: `data/overlays/sides_hand.json` line `river-1199-steep-slopes` (cliff; `side_kinds.py --add-line`), `data/sides/side_kinds.json` rebuilt (1199 south / 114522 north now `cliff`, neighbours' run counts 4->3); `readings.json` hand entry for mume:9380392: boundaries rock and side_kinds cliff north and south.
- **Result**: the runtime reading draws only a low row of stones; these sides are drawn by the baked land, so the cliff shows after the next **release bake** (face kinds from side_kinds.json). 1199 north stays an opening (1197's way down), rock on the river's face.
- **Undo**: drop the sides_hand line and run `tools/side_kinds.py` again; drop the readings.json entry.
- **Visual**: pending the bake.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
