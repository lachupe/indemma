---
id: "MAPEDIT.279"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e33316e84c0bc2244467d5285550225a"
requested_at: "2026-10-31T23:27:35Z"
closed: "2026-11-15"
---

# MAPEDIT.279 — this room should be below the one to the up, it's a bottom of the well

## Request and captured context

```json
{
  "context": {
    "current_room": "17874",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17874"
  },
  "created_at": "2026-10-31T23:27:35Z",
  "description": "this room should be below the one to the up, it's a bottom of the well",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e33316e84c0bc2244467d5285550225a",
  "rooms": [
    {
      "authored": {
        "centre": [
          129.0,
          -83.0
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
          129.0,
          -83.0,
          1.66015625
        ]
      },
      "key": "mume:13897485",
      "map_id": "17874",
      "mmapper_cell": [
        129,
        -83,
        0
      ],
      "name": "Bottom of the Well"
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

## Batch 2026-11-01

Bottom of the Well 17874 now at (129,-84), storey -1, directly below Thinker's Hill 2123, whose way down leads to it (a well, a real stacked place). Its west way out to Forgotten Trail 2122 stays.

Undo: drop the spec's lines (spec `tools/place_by_hand/hand_20261101_shire_west.json`, applied to data/overlays/layout_hand.json) and apply again. Visual acceptance: pending the user's look (capture in storage/mapedit-batch/2026-11-01/C1/).

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the batch's move above is on origin/main 4bf449eb8 (data/overlays/layout_hand.json); no follow-up left in this record. Nothing left to implement; status needs-verification until the user's look.
