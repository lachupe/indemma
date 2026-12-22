---
id: "MAPEDIT.209"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ea77e9c8047d6967e3e4d2e038f41661"
requested_at: "2026-10-31T12:59:35Z"
closed: "2026-11-15"
---

# MAPEDIT.209 — actually it would be better to move this room, rooms N W N W. all this rooms may be moves S E. this 

## Request and captured context

```json
{
  "context": {
    "current_room": "297",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "297"
  },
  "created_at": "2026-10-31T12:59:35Z",
  "description": "actually it would be better to move this room, rooms N W N W. all this rooms may be moves S E. this room should be then squeezed into room 1N of it, so that east / west connection works out okayish. rooms 292 and 293 then connect directly",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ea77e9c8047d6967e3e4d2e038f41661",
  "rooms": [
    {
      "authored": {
        "centre": [
          59.0,
          -52.0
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
          59.0,
          -52.0,
          -0.0254782605916262
        ]
      },
      "key": "fp:ddd40b8fe7fe",
      "map_id": "297",
      "mmapper_cell": [
        59,
        -52,
        0
      ],
      "name": "The Nan Duin"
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

## Batch 2026-10-31

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_east_lhun.json. 293-297 one south-east: 293 stretched over two cells to meet 292, 296 and 297 share one cell (297 beside 298). Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the batch's move above is on origin/main 4bf449eb8 (data/overlays/layout_hand.json); no follow-up left in this record. Nothing left to implement; status needs-verification until the user's look.
