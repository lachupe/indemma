---
id: "MAPEDIT.173"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.173"
owner: "unassigned"
request_id: "adf03f487e43a854bf706bce21fc8e5b"
requested_at: "2026-10-28T23:28:16Z"
closed: "2026-11-02"
---

# MAPEDIT.173 — Place the hut in the middle at least.

## Request and captured context

```json
{
  "context": {
    "current_room": "8896",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8896"
  },
  "created_at": "2026-10-28T23:28:16Z",
  "description": "Place the hut in the middle at least.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "adf03f487e43a854bf706bce21fc8e5b",
  "rooms": [
    {
      "authored": {
        "centre": [
          491.0,
          -72.0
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
          491.0,
          -72.0,
          2.39045524597168
        ]
      },
      "key": "mume:6773474",
      "map_id": "8896",
      "mmapper_cell": [
        491,
        -72,
        0
      ],
      "name": "A Ridge in the Fields"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-10-29): the hut is the village's one house mark (icon house) on the Small Village entrance north of A Ridge in the Fields (8896); it stood in the ridge cell's north-east corner (491.3125,-71.6875) and now stands in the middle of the cell, (491,-72), on both spaces that share the entrance (space:inside-a-small-village and the razed space:a-burnt-down-house), spec tools/place_by_hand/mapedit173_ridge_hut.json. found.json carries the old portal at (491.313,-71.687) (a derived copy): the found writer must refresh it once. Undo: put the two portals' at back to [491.3125,-71.6875] or drop the spec's lines. Look at: 8896's centre, the mark no longer in the corner, not blocking the ridge's ways. Visual acceptance: pending. Batch: branch mapedit/batch-159-173 (map-edit batch of 2026-10-29: MAPEDIT.159, 161, 171, 172, 173; 164 skipped).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
