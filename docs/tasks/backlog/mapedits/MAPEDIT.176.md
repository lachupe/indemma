---
id: "MAPEDIT.176"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9a0918ffa82657903a1ca545eede1b9e"
requested_at: "2026-10-31T11:46:52Z"
closed: "2026-11-15"
---

# MAPEDIT.176 — this room and room below are connected by a staircase. move this room and all of the room adjoint to

## Request and captured context

```json
{
  "context": {
    "current_room": "48",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "48"
  },
  "created_at": "2026-10-31T11:46:52Z",
  "description": "this room and room below are connected by a staircase. move this room and all of the room adjoint to this i guess layer 1n this will also merge the jump D N W S of this room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9a0918ffa82657903a1ca545eede1b9e",
  "rooms": [
    {
      "authored": {
        "centre": [
          23.0,
          -43.0
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          23.0,
          -43.0,
          -0.5
        ]
      },
      "key": "fp:ff93afd9ce34",
      "map_id": "48",
      "mmapper_cell": [
        22,
        -40,
        0
      ],
      "name": "Top of a Spiral Staircase"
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

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_blue_mountains.json. 48, 97311, 97310 and 97309 raised to the halls' storey 0 and one north, 48 straight over 18059 so the staircase meets. Left: 97309 west to 50 now diagonal. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Review round 1 (the user: "Keep the slight slope going down as on the left screen. Just move the room north, as you did and then slowly drop the elevation going east, as before."): 48, 97311, 97310 and 97309 keep the one cell north but are back on the halls' storey -1 (the first apply raised them to storey 0 and lost the slope); spec lines in tools/place_by_hand/hand_20261031_blue_mountains.json. 48 now stands in the cell of Base of a Spiral Staircase 18059 (23,-42,-1), joined by its up way. The slow drop of the floor going east is a height hand edit (data/overlays/heights_hand.json, another worker's file), not made here. Visual acceptance: pending, the user's look.

Review round 2 (the user: "what is the exit E E E S and then to the west? Is this some jump to somewhere?"): 97309 stretched over two cells (25,-44 and -43, size 1x2) so its west way to 50 meets it and its north way to 97310 still does; geo: both beside. Spec hand_20261031_blue_mountains.json.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the batch's move above is on origin/main 4bf449eb8 (data/overlays/layout_hand.json); no follow-up left in this record. Nothing left to implement; status needs-verification until the user's look.
