---
id: "MAPEDIT.794"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9e4ceb17e8443bd567ad6ee3cfac05d8"
requested_at: "2026-11-14T23:59:02Z"
superseded_by: "MAPEDIT.1119"
closed: "2026-12-02"
---

# MAPEDIT.794 — this room last too little area, it should have a better coverage and placement for the char

## Request and captured context

```json
{
  "context": {
    "current_room": "8467",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8467"
  },
  "created_at": "2026-11-14T23:59:02Z",
  "description": "this room last too little area, it should have a better coverage and placement for the char",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9e4ceb17e8443bd567ad6ee3cfac05d8",
  "rooms": [
    {
      "authored": {
        "centre": [
          457,
          -53
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          457,
          -53,
          17.5543479919434
        ]
      },
      "key": "mume:5553256",
      "map_id": "8467",
      "mmapper_cell": [
        457,
        -54,
        0
      ],
      "name": "Bottom of the Waterfall"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:59:07.385Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker note (batch mapedit-1115, 2026-11-15): Not done: the descriptions put the path up on the SOUTH side of the waterfall and the pool north; the hand placement (MAPEDIT.74) has 8469 north of 8467 and the river RV.1 south of 8469's middle. Moving 8469 south of the water means moving the river and 8470; needs the user's yes on the geometry.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Left 2026-11-19: not done in the pack. The user's word is clear (8469 Above a Waterfall south of the water), but it moves three things together: the stream RV.1 (rivers_hand.json) from A Sparkling Spring 8470 east past 8469's NORTH side and over the fall, 8469 and 8470 a row south of the water, and the pool of Bottom of the Waterfall 8467 ("a path leading up the rocks on the south side of the waterfall") under the fall with a larger cell (794); with MAPEDIT.36/74/75's moved rows around it. Needs its own worker with bake pictures.

## Root cause (2026-12-02)

Covered by FIX.791 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Superseded 2026-12-02 by MAPEDIT.1119

The same ask (8469 Above a Waterfall one west of 8467). It was left 'not done' in pack-1119; MAPEDIT.794 was then closed as done although nothing was done (FIX.791). MAPEDIT.1119 carries it, landed 926753752.
