---
id: "MAPEDIT.291"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9b6942b9b2aac3d84fa4fb1211922159"
requested_at: "2026-10-31T23:34:36Z"
closed: "2026-11-15"
---

# MAPEDIT.291 — place the northern house actually one north from here

## Request and captured context

```json
{
  "context": {
    "current_room": "2263",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2263"
  },
  "created_at": "2026-10-31T23:34:36Z",
  "description": "place the northern house actually one north from here",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9b6942b9b2aac3d84fa4fb1211922159",
  "rooms": [
    {
      "authored": {
        "centre": [
          144.0,
          -89.0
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
          144.0,
          -89.0,
          0.83135187625885
        ]
      },
      "key": "mume:15524351",
      "map_id": "2263",
      "mmapper_cell": [
        144,
        -89,
        0
      ],
      "name": "A Well-tended Plain"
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

space:inside-a-small-hobbit-hole Portal at (144,-88) size 1x1 (was centred 143.5, 2x1), one north of 2263; written by hand into layout_hand.json because the spec tool refuses an entry with older evidence. Spec: tools/place_by_hand/hand_20261101_shire_east.json. Undo: drop its lines (and the hand-written entries named in the spec's notes in this batch) and bake again. Picture: storage/mapedit-batch/2026-11-01/C2/.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the batch's move above is on origin/main 4bf449eb8 (data/overlays/layout_hand.json); no follow-up left in this record. Nothing left to implement; status needs-verification until the user's look.
