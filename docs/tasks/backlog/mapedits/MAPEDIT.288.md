---
id: "MAPEDIT.288"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "996e86b29a2ec8354221b29227ff1207"
requested_at: "2026-10-31T23:33:03Z"
closed: "2026-11-15"
---

# MAPEDIT.288 — this may be a half-a-room north of michel delving, also in the world

## Request and captured context

```json
{
  "context": {
    "current_room": "17700",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17700"
  },
  "created_at": "2026-10-31T23:33:03Z",
  "description": "this may be a half-a-room north of michel delving, also in the world",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "996e86b29a2ec8354221b29227ff1207",
  "rooms": [
    {
      "authored": {
        "centre": [
          134.0,
          -86.0
        ],
        "frame": "space:michel-delving",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:michel-delving",
        "position": [
          134.0,
          -86.0,
          0.0
        ]
      },
      "key": "mume:10599586",
      "map_id": "17700",
      "mmapper_cell": [
        134,
        -86,
        0
      ],
      "name": "The Mathom-house"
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

The Mathom-house 17700 is a world room, a half-deep strip at (134,-86.25) size 1x0.5, north of 1880. Reading: half a room = half the depth. Spec: tools/place_by_hand/hand_20261101_shire_east.json. Undo: drop its lines (and the hand-written entries named in the spec's notes in this batch) and bake again. Picture: storage/mapedit-batch/2026-11-01/C2/.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the batch's move above is on origin/main 4bf449eb8 (data/overlays/layout_hand.json); no follow-up left in this record. Nothing left to implement; status needs-verification until the user's look.
