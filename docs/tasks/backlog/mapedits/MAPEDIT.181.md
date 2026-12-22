---
id: "MAPEDIT.181"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1d41cd03bdffeb04a1dd71c2d361ce51"
requested_at: "2026-10-31T11:57:23Z"
closed: "2026-11-15"
---

# MAPEDIT.181 — this whole block of rooms must be moved 2 east, to match the actual main path way and avoid this jum

## Request and captured context

```json
{
  "context": {
    "current_room": "41",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "41"
  },
  "created_at": "2026-10-31T11:57:23Z",
  "description": "this whole block of rooms must be moved 2 east, to match the actual main path way and avoid this jump to the east. As far as I can see, the rest of the rooms matches well.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1d41cd03bdffeb04a1dd71c2d361ce51",
  "rooms": [
    {
      "authored": {
        "centre": [
          26.0,
          -45.0
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          26.0,
          -45.0,
          0.0
        ]
      },
      "key": "mume:9884469",
      "map_id": "41",
      "mmapper_cell": [
        26,
        -45,
        0
      ],
      "name": "Trader's Way"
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

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_blue_mountains.json. The block 36-44, 17261, 17262, 808, 81-84, 17652 and 35 two cells east. Left: 44 down to the Marble Staircase 18058 no longer straight over and under. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the batch's move above is on origin/main 4bf449eb8 (data/overlays/layout_hand.json); no follow-up left in this record. Nothing left to implement; status needs-verification until the user's look.
