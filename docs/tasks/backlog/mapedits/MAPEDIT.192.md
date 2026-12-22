---
id: "MAPEDIT.192"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "69b3a7a8e565ed24c88cebebd85dc77a"
requested_at: "2026-10-31T12:07:07Z"
closed: "2026-11-15"
---

# MAPEDIT.192 — this room could be moved N N E and be more visibly connected to the upper room. Right now the exit d

## Request and captured context

```json
{
  "context": {
    "current_room": "807",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "807"
  },
  "created_at": "2026-10-31T12:07:07Z",
  "description": "this room could be moved N N E and be more visibly connected to the upper room. Right now the exit down is in the least visible corner.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "69b3a7a8e565ed24c88cebebd85dc77a",
  "rooms": [
    {
      "authored": {
        "centre": [
          31.0,
          -61.0
        ],
        "frame": "space:end-of-a-corridor-halls",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:end-of-a-corridor-halls",
        "position": [
          31.0,
          -61.0,
          -2.0
        ]
      },
      "key": "fp:c5d13f4c6e37",
      "map_id": "807",
      "mmapper_cell": [
        30,
        -65,
        0
      ],
      "name": "A Watery Pit"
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

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_blue_mountains.json. Watery Pit 807 moved two north and one east, against 796, so the way down reads. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the batch's move above is on origin/main 4bf449eb8 (data/overlays/layout_hand.json); no follow-up left in this record. Nothing left to implement; status needs-verification until the user's look.
