---
id: "MAPEDIT.221"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fdcdac9c443cb0ad011f91384cfaa38c"
requested_at: "2026-10-31T14:01:29Z"
closed: "2026-11-15"
---

# MAPEDIT.221 — ok, i changed my mind. Just RAISE this and souther rooms, squeeze them and place right no top of the

## Request and captured context

```json
{
  "context": {
    "current_room": "982",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "982"
  },
  "created_at": "2026-10-31T14:01:29Z",
  "description": "ok, i changed my mind. Just RAISE this and souther rooms, squeeze them and place right no top of the room 929",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "fdcdac9c443cb0ad011f91384cfaa38c",
  "rooms": [
    {
      "authored": {
        "centre": [
          71.0,
          -65.0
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
          71.0,
          -65.0,
          0.440726906061172
        ]
      },
      "key": "mume:1829126",
      "map_id": "982",
      "mmapper_cell": [
        71,
        -65,
        0
      ],
      "name": "Loft"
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

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_east_lhun.json. Loft 982 and Attic 17692 a storey over Abandoned Farmhouse 929, sharing its cell, in the farmhouse's house space. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the batch's move above is on origin/main 4bf449eb8 (data/overlays/layout_hand.json); no follow-up left in this record. Nothing left to implement; status needs-verification until the user's look.
