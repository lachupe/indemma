---
id: "MAPEDIT.257"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "15a169b8076428f78d67f9f114b3875d"
requested_at: "2026-10-31T23:07:37Z"
closed: "2026-11-20"
---

# MAPEDIT.257 — this 3 rooms actually would make this exception of being a great miniature 3 rooms taking place of 2

## Request and captured context

```json
{
  "context": {
    "current_room": "110721",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110721"
  },
  "created_at": "2026-10-31T23:07:37Z",
  "description": "this 3 rooms actually would make this exception of being a great miniature 3 rooms taking place of 2 rooms",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "15a169b8076428f78d67f9f114b3875d",
  "rooms": [
    {
      "authored": {
        "centre": [
          56.0,
          -94.0
        ],
        "frame": "space:small-farmhouse",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:small-farmhouse",
        "position": [
          56.0,
          -94.0,
          0.0
        ]
      },
      "key": "mume:2231324",
      "map_id": "110721",
      "mmapper_cell": [
        56,
        -94,
        0
      ],
      "name": "Small Farmhouse"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-07 (batch e2-harlond, branch mapedit/1107-e2-harlond): the Small Farmhouse's three rooms (farmhouse, Herb Garden, Large Barn) are one miniature in the strip along the wall north of the farm fields, 2 x 0.5 cells at [55.5,-87.25]: the farmhouse's door meets Well-tended Farm 110567 and the barn's double doors meet Field of Flax 110568, the rooms in their order west to east (was drawn apart in the blank map six cells south). The user's two cells (55,-87) and (56,-87) were not free: Stony Meadow 110556 and Broad Meadow 110555 stand there (beyond the wall: "A tall stone fence blocks the way to the south"), so they keep the north halves and the miniature takes the south halves; all exits still meet. If whole cells were meant, those two meadows have to go somewhere else: a question for the user. Spec: hand_20261107_e2_harlond.json. Undo: drop the space entry and the two meadow lines. Visual acceptance: pending.

## Batch 2026-11-01

Left out, needs a design call. The farmhouse's 3 rooms (110721-110723) are entered north from Well-tended Farm 110567 at (55,-88), but every neighbouring cell holds a world room, and its own MMapper cells (56..58,-94) lie six cells south in blank map. As a miniature it would be a tiny 0.15-scale model in the farm's cell; 'taking the place of 2 rooms' needs the user to say which two world rooms' cells it takes. Nothing written; it stays a portal.

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Verify 2026-11-07 (Opus verifier, batch E2): PARTLY. The user said "two free cells", but meadows 110555/110556 stand there; the miniature takes their south halves (one room's area) and the meadows are halved. Open question for the user: whole cells (the meadows move elsewhere) or halves as now?

The user, 2026-11-08 (answer to the map-edit coordinator): "go as you suggest" — whole cells: the Small Farmhouse miniature (110721-110723) takes the two whole cells of Stony Meadow 110556 and Broad Meadow 110555 north of the farm fields, the size of two rooms ("3 rooms taking place of 2 rooms"); the two meadows move to a free place nearby (read their words and exits). Spec: tools/place_by_hand/hand_20261107_e2_harlond.json. No open question left.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): as the user answered on 2026-11-08 ("go as you suggest": whole cells): the Small Farmhouse miniature (110721-110723) takes the two cells (55,-87) and (56,-87) but their north quarter (2 x 0.75, was 2 x 0.5), Stony Meadow 110556 and Broad Meadow 110555 move a half cell north into the strip between it and Sloping Field 110590 / Small Paddock 110582, which keep three quarters of their cells; no free cell lies nearer, and so every way of the meadows still meets across a side (tools/place_by_hand/hand_20261107_e2_harlond.json). Undo: put the portal back to 2 x 0.5 at [55.5,-87.25], the meadows to -86.75 and drop the 110590 and 110582 lines. Visual acceptance: pending.
