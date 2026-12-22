---
id: "MAPEDIT.299"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "34f1bf1c6ab144dc9e231f757dc435f0"
requested_at: "2026-10-31T23:43:03Z"
closed: "2026-11-15"
---

# MAPEDIT.299 — i think the rooms E and E E should fit well. there is space for them now

## Request and captured context

```json
{
  "context": {
    "current_room": "108519",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "108519"
  },
  "created_at": "2026-10-31T23:43:03Z",
  "description": "i think the rooms E and E E should fit well. there is space for them now",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "34f1bf1c6ab144dc9e231f757dc435f0",
  "rooms": [
    {
      "authored": {
        "centre": [
          185.0,
          -64.0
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
          185.0,
          -64.0,
          1.18036687374115
        ]
      },
      "key": "mume:973598",
      "map_id": "108519",
      "mmapper_cell": [
        185,
        -64,
        0
      ],
      "name": "Path to Dwaling"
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

Fish Market 17242 (186,-64) and A Landing 17243 (187,-64), east and east east of 108519, stand in the world at their MMapper cells. Spec: tools/place_by_hand/hand_20261101_shire_east.json. Undo: drop its lines (and the hand-written entries named in the spec's notes in this batch) and bake again. Picture: storage/mapedit-batch/2026-11-01/C2/.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the batch's move above is on origin/main 4bf449eb8 (data/overlays/layout_hand.json); no follow-up left in this record. Nothing left to implement; status needs-verification until the user's look.
